create PROCEDURE stage.sp_Sync_Select_mapJobPAYDEDConfig
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will select all of the records from the mapJobPAYDEDConfig for the specified jobid.

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Larry Huse 6/28/16

History:	

Notes:		


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT 	mapJobID, 
		PolicyID, 
		Division, 
		PayrollBillIndicator,
		RecycledPremiumIndicator,
		SSNEEID,
		PremiumFactor,
		DataControlNumber,
		AllChangeIndicator,
		AccumulationTypeIndicator,
		DrawFrequency,
		BillDay,
		CustomerIdentifier 
FROM 	mapJobPAYDEDConfig
WHERE	mapJobID = @intJobsID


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
