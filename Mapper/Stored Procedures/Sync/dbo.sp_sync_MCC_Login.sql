CREATE PROCEDURE stage.sp_sync_MCC_Login


AS


/******************************************************************
Purpose :	This Proc will return data for the mccLogin table in MCC

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		5/16/2008	

History:	

Notes:		

Sample:

exec 	sp_sync_MCC_Login



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



SELECT	*
FROM 	mccLogin
ORDER BY
		UserName



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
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
