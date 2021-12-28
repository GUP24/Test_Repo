CREATE PROCEDURE stage.sp_sync_ESO_MasterJobTypes


AS


/******************************************************************
Purpose :	This Proc will return data for the ESO master job type list

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		5/21/2008	

History:	

Notes:		

Sample:

exec 	sp_sync_ESO_MasterJobTypes



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	*
FROM	mapESOMasterJobTypes
ORDER BY 
		mapESOMasterJobTypeID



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
