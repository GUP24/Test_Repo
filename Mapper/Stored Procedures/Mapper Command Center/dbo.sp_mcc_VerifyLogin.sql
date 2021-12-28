CREATE PROCEDURE stage.sp_mcc_VerifyLogin
					(	
						@varUserName	as varchar(255),
						@varPassword	as varchar(1000)
					)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Delta Dental Files


Inputs  :   EmployersID
			JobID
		
Returns :   0 		- Fail
			LoginID - Success
			-1 		- Password Change Required

History:	Christopher Richards	9/18/2002	Created
	
		Nathan Johnson		11/3/2004	Modified
		Changed lookup from 'email' to 'username'.



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intChangePassword	int
DECLARE	@intLoginID			int

/*************************************************
Verify the User Exists in the Database
*************************************************/
SELECT	@intLoginID = mccLoginID,
		@intChangePassword = ChangePassword
FROM	mccLogin
WHERE	UserName = @varUserName
AND		Password = @varPassword
AND		Active = 1

IF	@@ROWCOUNT = 0
	RETURN 0
ELSE
	BEGIN
	IF	@intChangePassword = 1
		RETURN -1
	ELSE
		RETURN @intLoginID
	END
	

IF @@ERROR != 0 
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
