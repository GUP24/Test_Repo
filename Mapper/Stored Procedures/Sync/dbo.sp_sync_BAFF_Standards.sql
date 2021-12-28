CREATE PROCEDURE stage.sp_sync_BAFF_Standards
					
AS


/******************************************************************
Purpose :	This Proc will return data for the BAFF Standards

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		06/02/2008	

History:	

Notes:		

Sample:

exec 	sp_sync_BAFF_Standards 



*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	*
FROM	mapBAFFStandard
ORDER BY
		mapBAFFStandardID 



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
			WHEN 1 THEN 'Cannot locate mapBAFFStandard table'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
