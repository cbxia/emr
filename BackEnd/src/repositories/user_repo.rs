use sqlx::PgPool;
use crate::models::User;
use crate::utils::Result;

#[derive(Clone)]
pub struct UserRepository {
    pool: PgPool,
}

impl UserRepository {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    pub async fn find_by_username(&self, username: &str) -> Result<Option<User>> {
        let user = sqlx::query_as!(
            User,
            r#"
            SELECT id, username, email, password_hash, first_name, last_name, middle_name,
                   title, specialty, npi_number, is_active, must_change_password,
                   failed_login_attempts, account_locked_until, last_login_at,
                   created_at, updated_at
            FROM emr.users
            WHERE username = $1 AND is_deleted = false
            "#,
            username
        )
        .fetch_optional(&self.pool)
        .await?;

        Ok(user)
    }

    pub async fn find_by_id(&self, id: i64) -> Result<Option<User>> {
        let user = sqlx::query_as!(
            User,
            r#"
            SELECT id, username, email, password_hash, first_name, last_name, middle_name,
                   title, specialty, npi_number, is_active, must_change_password,
                   failed_login_attempts, account_locked_until, last_login_at,
                   created_at, updated_at
            FROM emr.users
            WHERE id = $1 AND is_deleted = false
            "#,
            id
        )
        .fetch_optional(&self.pool)
        .await?;

        Ok(user)
    }

    pub async fn get_user_roles(&self, user_id: i64) -> Result<Vec<String>> {
        let roles = sqlx::query_scalar!(
            r#"
            SELECT r.name
            FROM emr.roles r
            INNER JOIN emr.user_roles ur ON r.id = ur.role_id
            WHERE ur.user_id = $1
            "#,
            user_id
        )
        .fetch_all(&self.pool)
        .await?;

        Ok(roles)
    }

    pub async fn update_last_login(&self, user_id: i64) -> Result<()> {
        sqlx::query!(
            r#"
            UPDATE emr.users
            SET last_login_at = CURRENT_TIMESTAMP,
                failed_login_attempts = 0,
                account_locked_until = NULL
            WHERE id = $1
            "#,
            user_id
        )
        .execute(&self.pool)
        .await?;

        Ok(())
    }

    pub async fn increment_failed_login(&self, user_id: i64) -> Result<()> {
        sqlx::query!(
            r#"
            UPDATE emr.users
            SET failed_login_attempts = failed_login_attempts + 1,
                account_locked_until = CASE 
                    WHEN failed_login_attempts >= 4 
                    THEN CURRENT_TIMESTAMP + INTERVAL '30 minutes'
                    ELSE NULL
                END
            WHERE id = $1
            "#,
            user_id
        )
        .execute(&self.pool)
        .await?;

        Ok(())
    }

    pub async fn update_password(&self, user_id: i64, password_hash: &str) -> Result<()> {
        sqlx::query!(
            r#"
            UPDATE emr.users
            SET password_hash = $2,
                must_change_password = false,
                updated_at = CURRENT_TIMESTAMP
            WHERE id = $1
            "#,
            user_id,
            password_hash
        )
        .execute(&self.pool)
        .await?;

        Ok(())
    }
}
