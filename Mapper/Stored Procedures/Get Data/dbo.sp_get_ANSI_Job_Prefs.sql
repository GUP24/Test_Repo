CREATE PROCEDURE stage.sp_get_ANSI_Job_Prefs
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intTestMode 		as int OUTPUT,
								@intNextYearMode	as int OUTPUT,
								@intTrackChanges	as int OUTPUT,
								@intAuditMode		as int OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will get the Pref information for a Job

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		6/11/2002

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


/************************************************
Make sure that we get the information from the 
	mapJobsPrefs Table
************************************************/
SELECT 	@intTestMode = TestMode, 
		@intNextYearMode = NextYearMode,
		@intTrackChanges = OutBoundChangesOnly,
		@intAuditMode = AuditMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

/************************************************
Raise an Error if there were no Records in the Table
************************************************/
IF @@ROWCOUNT = 0
	BEGIN
	SET		@intError = 2
	GOTO	ERRORHANDLER
	END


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
			WHEN 1 THEN 'Error There was a Problem getting the information from the mapPrefs Table'
			WHEN 2 THEN 'Error There were no Records in the mapJobsPrefs Table for Job ' + CAST(@intJobsID as varchar)
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
