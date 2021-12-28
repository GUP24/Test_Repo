CREATE PROCEDURE [Stage].[sp_JobLogic_SOM_S20_InitialMailers_ESO]
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from
			Campus to ESO for State of Michigan Initial Mailers

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		04/20/2006		Created per TD #1236 (BAEDI) and ITG #37427

History:	Richard W Collins		05/16/2006		Converted to DP.NET

			Richard W Collins		07/24/2006		Modified	TD #922 (BAEDI), ITG #39198
			Removed call to ZeroPad

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int
DECLARE		@intTestMode		int
DECLARE		@intAuditMode		int
DECLARE		@intTrackChanges	int

SET 		@intEmployersID		= 86
SET			@intJobsID 			= 889
SET			@intLogLoadID 		= -1
SET			@intTestMode 		= 1
SET			@intAuditMode		= 0
SET			@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SOM_S20_InitialMailers_ESO]	@intEmployersID, 
														@intJobsID,
														@intLogLoadID,
														@intTestMode,
														@intAuditMode,
														@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
DECLARE @dtePlanStartDate		datetime

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 86
	SET		@intJobsID 			= 889
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SOM_S20_InitialMailers_ESO'

SET @dtePlanStartDate = cast('4-1-2006' as datetime)

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/



/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS20InitialMailerESO', 'EE_Birth_Date',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSOMS20InitialMailerESO', 'EE_Hire_Date', 101
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSOMS20InitialMailerESO', 'EE_Salary'


SET @varLogMsg = 'Business Rules'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		EE_Country
*************************************************************************/
UPDATE	DO
SET		[EE_Country] = 
			CASE
				WHEN [EE_State] IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CANADA'
				WHEN [EE_State] = 'FC' THEN Upper([EE_Country])
				ELSE 'USA'
			END
FROM	DataOutSOMS20InitialMailerESO AS DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'EE Country Logic', 1
/*************************************************************************
		Create table to save age as of Plan Year Start Date
*************************************************************************/	

CREATE TABLE #Ages
(
	PersonsID int NOT NULL,
	Age		int NULL
)

INSERT INTO #Ages 
SELECT 	DO.[PersonsID], dbo.CalcAge(Cast(DO.[EE_Birth_Date] as datetime), @dtePlanStartDate)
FROM	DataOutSOMS20InitialMailerESO DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, '#Ages Table Populated', 1

/*************************************************************************
		Create table to hold Rates
*************************************************************************/

CREATE TABLE #Rates
(
	AgeMin		int NULL,
	AgeMax		int NULL,
	NonTobacco		float NULL,
	Tobacco		float NULL
	
)	

Insert into #Rates
SELECT 0,	24,		0.258,	0.462 	UNION ALL
SELECT 25,	29,		0.309,	0.526	UNION ALL
SELECT 30,	34,		0.411,	0.669 	UNION ALL
SELECT 35,	39,		0.466,	1.015 	UNION ALL
SELECT 40,	44,		0.618,	1.546 	UNION ALL
SELECT 45,	49,		0.905,	2.451 	UNION ALL
SELECT 50,	54,		1.643,	4.112 	UNION ALL
SELECT 55,	59,		3.369,	5.769 	UNION ALL
SELECT 60,	64,		5.308,	8.529 	UNION ALL
SELECT 65,	69,		9.462,	14.169 	UNION ALL
SELECT 70,	74,		17.229,	24.886 	UNION ALL
SELECT 75,	200,	35.225,	45.448
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, '#Rates Table Populated', 1


/*************************************************************************
		Update Rates in Misc Fields
*************************************************************************/

UPDATE	DO
SET		DO.[Misc1] = R.[Tobacco],
		DO.[Misc2] = R.[NonTobacco]
FROM	#Rates R
			inner join DataOutSOMS20InitialMailerESO DO
				on DO.[mapJobsID] = @intJobsID
			INNER JOIN	#Ages 	A 	
				ON 	A.[PersonsID] = DO.[PersonsID]
					AND		A.[Age] BETWEEN R.[AgeMin] AND R.[AgeMax]
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Rates in Misc Fields', 1


DROP TABLE #Rates
DROP TABLE #Ages




/*************************************************************************
HEADER / TRAILER
*************************************************************************/


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN
go
dba.stagetodbo
go
