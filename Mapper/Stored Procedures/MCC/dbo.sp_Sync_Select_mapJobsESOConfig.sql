CREATE PROCEDURE stage.sp_Sync_Select_mapJobsESOConfig
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will Select all data from the mapJobsESOConfig to sync into a new mapper region

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	1/26/2009

History:	

Notes:		


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT 	[mapJobsESOConfigID],
		[mapJobsID], 
		[ProductBAFFCode],
		[OptionBAFFCode]
FROM 	[mapJobsESOConfig]
WHERE	mapJobsID = @intJobsID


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
			WHEN 1 THEN 'Error There was a Problem Selecting data for mapJobsESOConfig'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
