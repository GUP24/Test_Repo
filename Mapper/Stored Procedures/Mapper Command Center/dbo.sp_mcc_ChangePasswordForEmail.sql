CREATE PROCEDURE stage.sp_mcc_ChangePasswordForEmail
								(	
									@varEmail		as varchar(255),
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

Authors	:	Christopher Richards		9/18/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intChangePassword	int
DECLARE	@intLoginID			int

/*************************************************
Update the Password in the Database
*************************************************/
UPDATE	mccLogin
SET		Password = @varPassword,
		ChangePassword = 0
WHERE	EmailAddress = @varEmail

IF	@@ROWCOUNT = 1
	BEGIN
	SELECT	@intLoginID = mccLoginID
	FROM	mccLogin
	WHERE	EmailAddress = @varEmail
	
	RETURN @intLoginID
	
	END
ELSE
	RETURN 0
	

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

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
