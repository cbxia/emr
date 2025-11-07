use jsonwebtoken::{decode, encode, DecodingKey, EncodingKey, Header, Validation};
use chrono::Utc;
use crate::models::{Claims, User, LoginRequest, LoginResponse, UserResponse};
use crate::repositories::UserRepository;
use crate::utils::{AppError, Result, encryption};
use crate::config::Settings;

#[derive(Clone)]
pub struct AuthService {
    user_repo: UserRepository,
    jwt_secret: String,
    jwt_expiration_hours: i64,
    refresh_expiration_days: i64,
}

impl AuthService {
    pub fn new(user_repo: UserRepository, settings: &Settings) -> Self {
        Self {
            user_repo,
            jwt_secret: settings.jwt.secret.clone(),
            jwt_expiration_hours: settings.jwt.expiration_hours,
            refresh_expiration_days: settings.jwt.refresh_expiration_days,
        }
    }

    pub async fn login(&self, req: LoginRequest) -> Result<LoginResponse> {
        // Find user
        let user = self
            .user_repo
            .find_by_username(&req.username)
            .await?
            .ok_or_else(|| AppError::Unauthorized("Invalid username or password".to_string()))?;

        // Check if account is locked
        if let Some(locked_until) = user.account_locked_until {
            if locked_until > Utc::now() {
                return Err(AppError::Unauthorized(
                    "Account is temporarily locked due to too many failed login attempts".to_string(),
                ));
            }
        }

        // Check if user is active
        if !user.is_active {
            return Err(AppError::Unauthorized("Account is inactive".to_string()));
        }

        // Verify password
        if !encryption::verify_password(&req.password, &user.password_hash)? {
            // Increment failed login attempts
            let _ = self.user_repo.increment_failed_login(user.id).await;
            return Err(AppError::Unauthorized("Invalid username or password".to_string()));
        }

        // Get user roles
        let roles = self.user_repo.get_user_roles(user.id).await?;

        // Update last login
        self.user_repo.update_last_login(user.id).await?;

        // Generate tokens
        let access_token = self.generate_access_token(&user, &roles)?;
        let refresh_token = self.generate_refresh_token(&user)?;

        Ok(LoginResponse {
            access_token,
            refresh_token,
            expires_in: self.jwt_expiration_hours * 3600,
            user: UserResponse {
                id: user.id,
                username: user.username,
                email: user.email,
                first_name: user.first_name,
                last_name: user.last_name,
                middle_name: user.middle_name,
                title: user.title,
                specialty: user.specialty,
                npi_number: user.npi_number,
                is_active: user.is_active,
                roles,
            },
        })
    }

    pub fn generate_access_token(&self, user: &User, roles: &[String]) -> Result<String> {
        let now = Utc::now().timestamp();
        let expiration = now + (self.jwt_expiration_hours * 3600);

        let claims = Claims {
            sub: user.id,
            username: user.username.clone(),
            email: user.email.clone(),
            roles: roles.to_vec(),
            exp: expiration,
            iat: now,
        };

        encode(
            &Header::default(),
            &claims,
            &EncodingKey::from_secret(self.jwt_secret.as_bytes()),
        )
        .map_err(|e| AppError::Internal(anyhow::anyhow!("Failed to generate token: {}", e)))
    }

    pub fn generate_refresh_token(&self, user: &User) -> Result<String> {
        let now = Utc::now().timestamp();
        let expiration = now + (self.refresh_expiration_days * 24 * 3600);

        let claims = Claims {
            sub: user.id,
            username: user.username.clone(),
            email: user.email.clone(),
            roles: Vec::new(), // No roles in refresh token
            exp: expiration,
            iat: now,
        };

        encode(
            &Header::default(),
            &claims,
            &EncodingKey::from_secret(self.jwt_secret.as_bytes()),
        )
        .map_err(|e| AppError::Internal(anyhow::anyhow!("Failed to generate refresh token: {}", e)))
    }

    pub fn verify_token(&self, token: &str) -> Result<Claims> {
        decode::<Claims>(
            token,
            &DecodingKey::from_secret(self.jwt_secret.as_bytes()),
            &Validation::default(),
        )
        .map(|data| data.claims)
        .map_err(|e| AppError::Unauthorized(format!("Invalid token: {}", e)))
    }

    pub async fn refresh(&self, refresh_token: &str) -> Result<LoginResponse> {
        let claims = self.verify_token(refresh_token)?;

        // Find user
        let user = self
            .user_repo
            .find_by_id(claims.sub)
            .await?
            .ok_or_else(|| AppError::Unauthorized("User not found".to_string()))?;

        // Check if user is active
        if !user.is_active {
            return Err(AppError::Unauthorized("Account is inactive".to_string()));
        }

        // Get user roles
        let roles = self.user_repo.get_user_roles(user.id).await?;

        // Generate new tokens
        let access_token = self.generate_access_token(&user, &roles)?;
        let new_refresh_token = self.generate_refresh_token(&user)?;

        Ok(LoginResponse {
            access_token,
            refresh_token: new_refresh_token,
            expires_in: self.jwt_expiration_hours * 3600,
            user: UserResponse {
                id: user.id,
                username: user.username,
                email: user.email,
                first_name: user.first_name,
                last_name: user.last_name,
                middle_name: user.middle_name,
                title: user.title,
                specialty: user.specialty,
                npi_number: user.npi_number,
                is_active: user.is_active,
                roles,
            },
        })
    }

    pub async fn change_password(
        &self,
        user_id: i64,
        current_password: &str,
        new_password: &str,
    ) -> Result<()> {
        // Find user
        let user = self
            .user_repo
            .find_by_id(user_id)
            .await?
            .ok_or_else(|| AppError::NotFound("User not found".to_string()))?;

        // Verify current password
        if !encryption::verify_password(current_password, &user.password_hash)? {
            return Err(AppError::Unauthorized("Invalid current password".to_string()));
        }

        // Hash new password
        let new_hash = encryption::hash_password(new_password)?;

        // Update password
        self.user_repo.update_password(user_id, &new_hash).await?;

        Ok(())
    }
}
