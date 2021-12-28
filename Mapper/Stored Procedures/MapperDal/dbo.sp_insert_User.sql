CREATE PROCEDURE stage.sp_insert_User
(
	@varUserID varchar(50),
	@varFirstName varchar(50),
	@varLastName varchar(50),
	@varEmailAddress varchar(100),
	@intSecurityLevelID int
)
AS  
  
/******************************************************************  
Purpose	:	This Proc will create a new user in the mapUser table

Inputs  :	
    
Returns :	
  
Authors :	Jeremy Gannaway		11/22/2011  
  
History	:    
 
Notes	:  

*******************************************************************/  

IF NOT EXISTS (SELECT UserID FROM mapUser WHERE UserID = @varUserID)
BEGIN
	INSERT INTO mapUser (
		UserID, 
		FirstName, 
		LastName, 
		EmailAddress, 
		mapSecurityLevelID, 
		DataChangeDate,
		AuditLogonID)
	SELECT 
		@varUserID,
		@varFirstName,
		@varLastName,
		@varEmailAddress,
		@intSecurityLevelID,
		GETDATE(),
		SUSER_SNAME()
END
ELSE
BEGIN
	UPDATE mapUser
	SET FirstName = @varFirstName, 
		LastName = @varLastName, 
		EmailAddress = @varEmailAddress, 
		mapSecurityLevelID = @intSecurityLevelID, 
		DataChangeDate = GETDATE(),
		AuditLogonID = SUSER_SNAME()
	WHERE UserID = @varUserID		
END

GO

EXEC	dba.StageToDBO

GO