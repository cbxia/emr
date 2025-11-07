use validator::Validate;
use crate::utils::errors::{AppError, Result};

/// Validate MRN format (8-20 alphanumeric characters)
pub fn validate_mrn(mrn: &str) -> Result<()> {
    if mrn.len() < 8 || mrn.len() > 20 {
        return Err(AppError::Validation(
            "MRN must be 8-20 characters long".to_string(),
        ));
    }
    
    if !mrn.chars().all(|c| c.is_alphanumeric()) {
        return Err(AppError::Validation(
            "MRN must contain only alphanumeric characters".to_string(),
        ));
    }
    
    Ok(())
}

/// Validate NPI number format (10 digits)
pub fn validate_npi(npi: &str) -> Result<()> {
    if npi.len() != 10 {
        return Err(AppError::Validation(
            "NPI must be exactly 10 digits".to_string(),
        ));
    }
    
    if !npi.chars().all(|c| c.is_numeric()) {
        return Err(AppError::Validation(
            "NPI must contain only numeric digits".to_string(),
        ));
    }
    
    Ok(())
}

/// Validate email format
pub fn validate_email(email: &str) -> Result<()> {
    if !email.contains('@') || !email.contains('.') {
        return Err(AppError::Validation("Invalid email format".to_string()));
    }
    Ok(())
}

/// Validate struct with validator crate
pub fn validate_struct<T: Validate>(data: &T) -> Result<()> {
    data.validate()
        .map_err(|e| AppError::Validation(e.to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_mrn_validation() {
        assert!(validate_mrn("MRN12345678").is_ok());
        assert!(validate_mrn("ABC123XYZ").is_ok());
        assert!(validate_mrn("ABC").is_err());
        assert!(validate_mrn("MRN-123").is_err());
    }

    #[test]
    fn test_npi_validation() {
        assert!(validate_npi("1234567890").is_ok());
        assert!(validate_npi("123").is_err());
        assert!(validate_npi("12345678AB").is_err());
    }
}
