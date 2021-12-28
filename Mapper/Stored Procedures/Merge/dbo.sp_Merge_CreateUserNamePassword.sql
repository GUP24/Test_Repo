CREATE PROCEDURE stage.sp_Merge_CreateUserNamePassword
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intLogLoadID	as int
								)


AS


/******************************************************************
Purpose :   This stored procedure creates user name and passwords
			for new employees and terminations.
			
			Also inserts new hires into incLogonSync table
			

Inputs  :   @intEmployersID
			@intJobsID
		
Returns :   None

Authors	:	Gopala								04/21/2009		TD #3458

History:	Richard Collins						06/29/2009		
			Reversed order of Fix invalid char / check duplicate coding in SP
			
			Gopala								08/20/2009		TD #3541
			Added new SP to compare usernames from Mapper to Campus to ensure no
			duplicates exist between current H01 and existing campus data.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)
DECLARE @varLogMsg				varchar(200)

Declare @DefaultUserFlag int  
Declare @UserPwdID int  

DECLARE @varStoredProc			varchar(200)
SET @varStoredProc = 'sp_Merge_CreateUserNamePassword'

/******************************************************************
	Create UserID and Passwords
******************************************************************/

SET @varLogMsg = 'Create User name and Password'

/******************************************************************
	Create User name and Passwords
******************************************************************/
-- Check the Flag logic in the Employers table to see if default logic applies

SELECT  @DefaultUserFlag = DefaultUserPwdFlag   
FROM camEmployers 
WHERE EmployersID = @intEmployersID 
AND CensusLoadUserFlag = 0 

 If @DefaultUserFlag = 0 -- Default User name and Password  
    Begin  
     -- For UserName  
     Select @UserPwdID = eeUserPasswordID from cameeUserPassword where DefaultRuleFlag = 0 and UserPasswordFlag = 0  
     exec dbo.sp_Merge_GenerateUserNamePassword @intEmployersID , @intJobsID, @intLogLoadID, @UserPwdID
     -- ForPassword  
     Select @UserPwdID = eeUserPasswordID from cameeUserPassword where DefaultRuleFlag = 0 and UserPasswordFlag = 1  
     exec dbo.sp_Merge_GenerateUserNamePassword @intEmployersID , @intJobsID, @intLogLoadID, @UserPwdID 
    End  
 
 Else -- Take Defined User Name and Password  
 
 	Begin  
     -- For UserName  
     Select @UserPwdID = UserPasswordID from EmployerUserPasswordCampus where EmployersID = @intEmployersID and UserPasswordFlag = 0  
     exec dbo.sp_Merge_GenerateUserNamePassword @intEmployersID ,  @intJobsID, @intLogLoadID, @UserPwdID
     -- ForPassword  
     Select @UserPwdID = UserPasswordID from EmployerUserPasswordCampus where EmployersID = @intEmployersID and UserPasswordFlag = 1  
     exec dbo.sp_Merge_GenerateUserNamePassword @intEmployersID , @intJobsID, @intLogLoadID, @UserPwdID
    End  

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************************************
	Business rules to detect and fix duplicate username and invalid characters
*******************************************************************************/
SET @varLogMsg = 'Fix invalid characters in User names'

EXEC sp_br_Fix_InvalidChar_UserName @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Fix Duplicate User names'

EXEC sp_Merge_br_Fix_Duplicate_UserName @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Fix Duplicate User names - Campus'

EXEC sp_Merge_br_Fix_Duplicate_UserName_Campus @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/******************************************************************************
	Insert into incLogonSync tables for New hires (inserts) only
*******************************************************************************/
SET @varLogMsg = 'Insert into incLogonSync table'


Insert 	into incLogonSync
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		LogonID, 
		UserName, 
		PassLevel, 
		DBConfigId, 
		FirstLogon, 
		LogonType, 
		ePassword, 
		DataChangeDate,
		AuditLogonID,
		ChangeFlag
		) 
SELECT	
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		NULL, 
		P.[InitialUserName], 
		3, 
		1, 
		1, 
		1, 
		pwdencrypt(Lower(P.[InitialPassword])), 
		GETDATE(),
		-99,
		CASE P.[ChangeFlag]
			WHEN 'I' THEN 'I'
			ELSE NULL
		END
FROM	Persons50 AS P
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[ChangeFlag]	IN ('I', 'U')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem creating userid and password'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
