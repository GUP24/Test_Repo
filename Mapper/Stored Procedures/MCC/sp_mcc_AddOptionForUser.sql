CREATE PROCEDURE [dbo].[sp_mcc_AddOptionForUser]	(
						@intLoginID int,
						@intOptionID int
						)

AS


/******************************************************************

History:	Nathan Johnson		02/14/2005	Created

*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError	int
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)


--First Delete the options assigned to this user.
INSERT INTO mccLoginOption
SELECT @intLoginID, @intOptionID, 1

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
			WHEN 1 THEN 'Error There was a Problem Inserting into mccLoginOption'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN 

go
dba.stagetodbo
go
