CREATE PROCEDURE [dbo].[sp_mcc_ResetPasswordForUserName] (@varUserName as varchar(255))

AS


/******************************************************************
		
History:	Nathan Johnson		2/14/2005	Created
		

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
SET	[Password] = DEFAULT,
	[ChangePassword] = 1
WHERE	UserName = @varUserName

	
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
