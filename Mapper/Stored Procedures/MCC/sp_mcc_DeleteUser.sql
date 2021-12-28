CREATE PROCEDURE [dbo].[sp_mcc_DeleteUser]	(@intLoginID int)

AS


/******************************************************************

History:	Nathan Johnson		11/3/2004	Created

*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError	int
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)


--First Delete the options assigned to this user.
DELETE FROM mccLoginOption 
WHERE mccLoginID = @intLoginID

	IF @@ERROR != 0 
		BEGIN
			SET 	@intError = 1
			GOTO	ERRORHANDLER
		END


-- Then Delete the user.
DELETE FROM mccLogin
WHERE mccLoginID = @intLoginID

	IF @@ERROR != 0 
		BEGIN
			SET 	@intError = 2
			GOTO	ERRORHANDLER
		END

RETURN 

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting from mccLoginOption'
			WHEN 2 THEN 'Error There was a Problem Deleting from mccLogin'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN 

go
dba.stagetodbo
go
