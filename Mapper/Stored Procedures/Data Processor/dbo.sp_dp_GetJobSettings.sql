CREATE PROCEDURE stage.sp_dp_GetJobSettings
								(
								@intEmployersID 					as int, 
								@intJobsID 							as int,
								@intTestMode 						as int OUTPUT,
								@intNextYearMode					as int OUTPUT,
								@intTrackChanges					as int OUTPUT,
								@intAuditMode						as int OUTPUT,
								@intJobType							as int OUTPUT,
								@varOutboundFilterPersons 			as varchar(1000) OUTPUT,
								@varOutboundFilterPersonCoverage 	as varchar(1000) OUTPUT,
								@varOutboundFilterDependents 		as varchar(1000) OUTPUT,
								@varOutboundFilterDependentCoverage	as varchar(1000) OUTPUT,
								@intCampusEmployerOverride			as int OUTPUT,
								@intConsolidateAppCvgNotApproved	as int OUTPUT,
								@intConsolidateTermed				as int OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will return all job preferences to be used in the DataProcessor.NET object (except for LoadLogID)

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		Created		01/09/2006

History:	

Notes:		

Sample:

DECLARE		@intEmployersID						int
DECLARE		@intJobsID							int
DECLARE		@intTestMode						int
DECLARE		@intNextYearMode					int
DECLARE		@intTrackChanges					int
DECLARE		@intAuditMode						int
DECLARE		@intJobType						int
DECLARE		@varJobDirection					varchar(10)
DECLARE		@varOutboundFilterPersons			varchar(1000)
DECLARE		@varOutboundFilterPersonCoverage	varchar(1000)
DECLARE		@varOutboundFilterDependents		varchar(1000)
DECLARE		@varOutboundFilterDependentCoverage	varchar(1000)
DECLARE		@intCampusEmployerOverride			int
DECLARE		@intConsolidateAppCvgNotApproved	int
DECLARE		@intConsolidateTermed				int


SET			@intEmployersID 	=	xx
SET			@intJobsID			=	xx

exec 	sp_dp_GetJobSettings 	@intEmployersID, 
								@intJobsID,
								@intTestMode OUTPUT,
								@intNextYearMode OUTPUT,
								@intTrackChanges OUTPUT,
								@intAuditMode OUTPUT,
								@intJobType	  OUTPUT,
								@varOutboundFilterPersons OUTPUT,
								@varOutboundFilterPersonCoverage OUTPUT,
								@varOutboundFilterDependents OUTPUT,
								@varOutboundFilterDependentCoverage OUTPUT,
								@intCampusEmployerOverride OUTPUT,
								@intConsolidateAppCvgNotApproved OUTPUT,
								@intConsolidateTermed OUTPUT
								
							


PRINT	(@intTestMode)
PRINT	(@intNextYearMode)
PRINT	(@intTrackChanges)
PRINT	(@intAuditMode)
PRINT	(@intJobType)
PRINT	(@varOutboundFilterPersons)
PRINT	(@varOutboundFilterPersonCoverage)
PRINT	(@varOutboundFilterDependents)
PRINT	(@varOutboundFilterDependentCoverage)
PRINT	(@intCampusEmployerOverride)
PRINT	(@intConsolidateAppCvgNotApproved)
PRINT	(@intConsolidateTermed)



*******************************************************************/

DECLARE	@intError							int
DECLARE	@varMessage							varchar(255)
DECLARE	@varSPName							varchar(50)
DECLARE @varCampusEmployerOverride 			varchar(10)
DECLARE @varConsolidateAppCvgNotApproved 	varchar(10)
DECLARE @varConsolidateTermed				varchar(10)


/********************************************
DECLARE		@intEmployersID						int
DECLARE		@intJobsID							int
DECLARE		@intTestMode						int
DECLARE		@intNextYearMode					int
DECLARE		@intTrackChanges					int
DECLARE		@intAuditMode						int
DECLARE 	@intJobType							int
DECLARE		@varOutboundFilterPersons			varchar(1000)
DECLARE		@varOutboundFilterPersonCoverage	varchar(1000)
DECLARE		@varOutboundFilterDependents		varchar(1000)
DECLARE		@varOutboundFilterDependentCoverage	varchar(1000)
DECLARE		@intCampusEmployerOverride			int
DECLARE		@intConsolidateAppCvgNotApproved	int
DECLARE		@intConsolidateTermed				int

SET			@intEmployersID 	=	xx
SET			@intJobsID			=	xx
*********************************************/

/************************************************
	mapJobsPrefs 
************************************************/
SELECT 	@intTestMode = TestMode, 
		@intNextYearMode = NextYearMode,
		@intTrackChanges = OutBoundChangesOnly,
		@intAuditMode = AuditMode,
		@varOutboundFilterPersons = OutboundFilterPersons,
		@varOutboundFilterPersonCoverage = OutboundFilterPersonCoverage,
		@varOutboundFilterDependents = OutboundFilterDependents,
		@varOutboundFilterDependentCoverage = OutboundFilterDependentCoverage
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

/************************************************
Raise an Error if there were no Records in the Table
************************************************/
IF @@ROWCOUNT = 0
	BEGIN
	SET		@intError = 1
	GOTO	ERRORHANDLER
	END

/************************************************
	mapJobType 
************************************************/
SELECT 	@intJobType = mapJobsTypeID
FROM 	mapJobs
WHERE 	mapJobsID = @intJobsID

/************************************************
Raise an Error if there were no Records in the Table
************************************************/
IF @@ROWCOUNT = 0
	BEGIN
	SET		@intError = 2
	GOTO	ERRORHANDLER
	END
	
/*************************************************************************
	Get Campus Employer Override if Present
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'EmployerOverride',
							@varCampusEmployerOverride OUTPUT	
							
IF(ISNULL(@varCampusEmployerOverride,'') != '')							
	SET @intCampusEmployerOverride = Cast(@varCampusEmployerOverride as int)
ELSE
	SET @intCampusEmployerOverride = -1
	

/*************************************************************************
	Get flag for ConsolidateAppCvgNotApproved
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'ConsolidateAppCvgNotApproved',
							@varConsolidateAppCvgNotApproved OUTPUT	
							

SET @intConsolidateAppCvgNotApproved = Cast(ISNULL(@varConsolidateAppCvgNotApproved,0) as int)


/*************************************************************************
	Get flag for ConsolidateTermed
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'ConsolidateTermed',
							@varConsolidateTermed OUTPUT	
							

SET @intConsolidateTermed = Cast(ISNULL(@varConsolidateTermed,0) as int)

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			
			WHEN 1 THEN 'Error There were no Records in the mapJobsPrefs Table for Job ' + CAST(@intJobsID as varchar)
			WHEN 2 THEN 'Error There were no Records in the mapJobs Table for Job ' + CAST(@intJobsID as varchar)
			WHEN 3 THEN 'Error There was a Problem getting the mapFileLoadLogID for Job ' + CAST(@intJobsID as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
