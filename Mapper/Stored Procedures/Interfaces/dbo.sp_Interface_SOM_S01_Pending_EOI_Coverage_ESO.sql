   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_SOM_S01_Pending_EOI_Coverage_ESO]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_SOM_S01_Pending_EOI_Coverage_ESO]
GO


CREATE PROCEDURE [dbo].[sp_Interface_SOM_S01_Pending_EOI_Coverage_ESO]
			(
			@intEmployersID as int, 
			@intJobsID 		as int
			)


AS


/******************************************************************
Purpose :	This Proc will do a Pending EOI Coverage Pull for SOM to ESO

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		03/06/2006

History:	Richard W Collins		03/06/2006		Created		TD #1102 (BAEDI), ITG #35524

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int

SET 		@intEmployersID		= 85
SET			@intJobsID 			= 859

exec 		sp_Interface_SOM_S01_Pending_EOI_Coverage_ESO 	@intEmployersID, @intJobsID

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @varConsolidateAppCvgNotApproved varchar(10)
DECLARE @intConsolidateAppCvgNotApproved varchar(10)


/*  
DECLARE #tblPendingEOI Table(  
 PersonsID int,  
 PendingPersRecordID int,
 ProductBAFFCode varchar(20),
 OptionBAFFCode varchar(20)
 	)
 */


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 85
	SET 	@intJobsID 			= 859
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	Check Job Registry for ConsolidateAppCvgNotApproved
	if ConsolidateAppCvgNotApproved = 1 then include AppCoverage with eeApprovalFlag  = 1 or 2
	otherwise only get eeApprovalFlag = 1 (default for most all jobs).
*************************************************************************/

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidateAppCvgNotApproved', @varConsolidateAppCvgNotApproved OUTPUT

SET @intConsolidateAppCvgNotApproved = Cast(ISNULL(@varConsolidateAppCvgNotApproved,0) as int)
	
/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID,
									@intConsolidateAppCvgNotApproved
									
/*************************************************************************
	Load AppPersonCoverageCampus Table from Campus
*************************************************************************/									
EXEC sp_dt_Out_GetCampusAppPersonCoverageTableEmployerKey_Truncate 		@intEmployersID, 
																		@intJobsID,
																		@intLogLoadID
									

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
exec sp_DATAOUT_$							@intEmployersID, 
											@intJobsID,
											@intLogLoadID
*/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
	Use only the most recently (by Assignment Date and Product)
	Pending Coverage Record
*************************************************************************/
Create Table #PPC
(
	PersonsID int NULL,
	PersonsCoverageID int NULL,
	ProductBAFFCode varchar(10) NULL,
	MaxAssignmentDate datetime NULL
)

INSERT 	INTO #PPC (PersonsID, ProductBAFFCode, MaxAssignmentDate)
SELECT 	P.[PersonsID], 
		PROD.[EmployerKey],
		Max(PPC.[AssignmentDate]) as MaxAssignmentDate
FROM	Persons50 P
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID] 			= P.[PersonsID]	
 		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	P.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('14','16','18')
AND		OPT.[OptOutFlag] = 0 
GROUP BY
		P.[PersonsID], 
		PPC.[PersonsCoverageID], 
		PROD.[EmployerKey]

				
		


		

		
/*************************************************************************
	Update EEVoluntaryLifeCurrentVolume
*************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeCurrentVolume] 	= PC.[Volume]
FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID] 			= P.[PersonsID]	
		INNER JOIN PersonCoverage50 PC
			ON  PC.[EmployersID] 			= P.[EmployersID]
			AND PC.[PersonsID] 				= P.[PersonsID]
			AND PC.[PersonsCoverageID]		= PPC.[PersonsCoverageID]
 		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #PPC as PCT
			ON	PCT.[PersonsID]				= P.[PersonsID]
			AND	PCT.[ProductBAFFCode]		= PROD.[EmployerKey]
			AND	PCT.[MaxAssignmentDate]		= PPC.[AssignmentDate]	
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					= '14'
AND		OPT.[EmployerKey] 					IN ('10','11')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16

/*************************************************************************
	Update SPVoluntaryLifeCurrentVolume
*************************************************************************/
UPDATE	DO
SET		DO.[SPVoluntaryLifeCurrentVolume] 	= PC.[Volume]
FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID] 			= P.[PersonsID]	
		INNER JOIN PersonCoverage50 PC
			ON  PC.[EmployersID] 			= P.[EmployersID]
			AND PC.[PersonsID] 				= P.[PersonsID]
			AND PC.[PersonsCoverageID]		= PPC.[PersonsCoverageID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #PPC as PCT
			ON	PCT.[PersonsID]				= P.[PersonsID]
			AND	PCT.[ProductBAFFCode]		= PROD.[EmployerKey]
			AND	PCT.[MaxAssignmentDate]		= PPC.[AssignmentDate]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					= '16'
AND		OPT.[EmployerKey] 					= '1'
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16

/*************************************************************************
	Update CHVoluntaryLifeCurrentVolume
*************************************************************************/
UPDATE	DO
SET		DO.[CHVoluntaryLifeCurrentVolume] 	= PC.[Volume]
FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID] 			= P.[PersonsID]	
		INNER JOIN PersonCoverage50 PC
			ON  PC.[EmployersID] 			= P.[EmployersID]
			AND PC.[PersonsID] 				= P.[PersonsID]
			AND PC.[PersonsCoverageID]		= PPC.[PersonsCoverageID]			
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #PPC as PCT
			ON	PCT.[PersonsID]				= P.[PersonsID]
			AND	PCT.[ProductBAFFCode]		= PROD.[EmployerKey]
			AND	PCT.[MaxAssignmentDate]		= PPC.[AssignmentDate]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('18')	
AND		OPT.[EmployerKey] 					IN ('1')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


/*************************************************************************
	Save PendingPersRecordID for the latest EOI Pending Record
*************************************************************************/
/*
INSERT INTO #tblPendingEOI 
SELECT 	PPC.[PersonsID],Max(PPC.[PendingPersRecordID]), PROD.[EmployerKey], OPT.[EmployerKey]
FROM	PendingPersCoverage50 PPC
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE 	mapJobsID 							= @intJobsID
AND		PROD.[EmployerKey] 					in ('14', '16', '18')
AND		PPC.[eeElectionTypeID] 				!= 16
GROUP BY
		PersonsID, PROD.[EmployerKey],OPT.[EmployerKey]
*/		

  
CREATE TABLE #tblPendingEOI
 (  
 PersonsID int,  
 PendingPersRecordID int,
 ProductBAFFCode varchar(20),
 OptionBAFFCode varchar(20)
  )
		
INSERT INTO #tblPendingEOI 
SELECT 	PPC.[PersonsID],Max(PPC.[PendingPersRecordID]), PROD.[EmployerKey], OPT.[EmployerKey]
FROM	PendingPersCoverage50 PPC
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #PPC as PCT
			ON	PCT.[PersonsID]				= PPC.[PersonsID]
			AND	PCT.[ProductBAFFCode]		= PROD.[EmployerKey]
			AND	PCT.[MaxAssignmentDate]		= PPC.[AssignmentDate]	
WHERE 	mapJobsID 							= @intJobsID
AND		PROD.[EmployerKey] 					in ('14', '16', '18')
AND		PPC.[eeElectionTypeID] 				!= 16
GROUP BY
		PPC.[PersonsID], PROD.[EmployerKey],OPT.[EmployerKey]

/*************************************************************************
	Update EEVoluntaryLifeRequestedVolume
*************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeRequestedVolume] = PPC.[Volume]
FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]
		INNER JOIN PendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
		INNER JOIN PersonSalaryValue50 AS PSV	
			ON	PSV.[EmployersID] 			= P.[EmployersID]
			AND	PSV.[PersonsID] 			= P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #tblPendingEOI AS t
			ON	PPC.[PendingPersRecordID] 	= t.[PendingPersRecordID]
			AND PPC.[PersonsID]				= t.[PersonsID]
			AND	PROD.[EmployerKey] 			= t.[ProductBAFFCode]
			AND	OPT.[EmployerKey] 			= t.[OptionBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('14')	
AND		OPT.[EmployerKey] 					IN ('10','11')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16



/*************************************************************************
	Update SPVoluntaryLifeRequestedVolume
*************************************************************************/
UPDATE	DO
SET		DO.[SPVoluntaryLifeRequestedVolume] = PPC.[Volume]
FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]
		INNER JOIN PendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
		INNER JOIN PersonSalaryValue50 AS PSV	
			ON	PSV.[EmployersID] 			= P.[EmployersID]
			AND	PSV.[PersonsID] 			= P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #tblPendingEOI AS t
			ON	PPC.[PendingPersRecordID] 	= t.[PendingPersRecordID]
			AND PPC.[PersonsID]				= t.[PersonsID]
			AND	PROD.[EmployerKey] 			= t.[ProductBAFFCode]
			AND	OPT.[EmployerKey] 			= t.[OptionBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('16')	
AND		OPT.[EmployerKey] 					IN ('1')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16



/*************************************************************************
	Update CHVoluntaryLifeRequestedVolume
*************************************************************************/
UPDATE	DO
SET		DO.[CHVoluntaryLifeRequestedVolume] = PPC.[Volume]
FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]
		INNER JOIN PendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
		INNER JOIN PersonSalaryValue50 AS PSV	
			ON	PSV.[EmployersID] 			= P.[EmployersID]
			AND	PSV.[PersonsID] 			= P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #tblPendingEOI AS t
			ON	PPC.[PendingPersRecordID] 	= t.[PendingPersRecordID]
			AND PPC.[PersonsID]				= t.[PersonsID]
			AND	PROD.[EmployerKey] 			= t.[ProductBAFFCode]
			AND	OPT.[EmployerKey] 			= t.[OptionBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('18')	
AND		OPT.[EmployerKey] 					IN ('1')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16

/*************************************************************************
	Update 	EEVoluntaryLifeAmtToBeUnderwritten
			SPVoluntaryLifeAmtToBeUnderwritten			
			CHVoluntaryLifeAmtToBeUnderwritten
*************************************************************************/

UPDATE	DO
SET		DO.[EEVoluntaryLifeAmtToBeUnderwritten] = Cast(Cast(DO.[EEVoluntaryLifeRequestedVolume] as Decimal(18,2)) - Cast(DO.[EEVoluntaryLifeCurrentVolume] as Decimal(18,2)) as varchar),
		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = Cast(Cast(DO.[SPVoluntaryLifeRequestedVolume] as Decimal(18,2)) - Cast(DO.[SPVoluntaryLifeCurrentVolume] as Decimal(18,2)) as varchar),
		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = Cast(Cast(DO.[CHVoluntaryLifeRequestedVolume] as Decimal(18,2)) - Cast(DO.[CHVoluntaryLifeCurrentVolume] as Decimal(18,2)) as varchar)
FROM	DataOutFriedkinC01PendingEOICoverageESO	 DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Set any Negative EEVoluntaryLifeAmtToBeUnderwritten, SPVoluntaryLifeAmtToBeUnderwritten Or CHVoluntaryLifeAmtToBeUnderwritten
	to Zero
*************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[EEVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[SPVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[CHVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID

/*************************************************************************
	Update Current Volume, Requested Volume and Amt to be underwritten to
	NULLs if Requested Volume is zero
*************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[EEVoluntaryLifeCurrentVolume] = NULL,
		DO.[EEVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[EEVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[SPVoluntaryLifeCurrentVolume] = NULL,
		DO.[SPVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[SPVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[CHVoluntaryLifeCurrentVolume] = NULL,
		DO.[CHVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[CHVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Update Event Indicator
*************************************************************************/
UPDATE	DO
SET		DO.[EventIndicator] = 	CASE
									WHEN PCT.[MaxAssignmentDate] < Cast('6-16-2006' as datetime) THEN 'A'
									ELSE 'O'
								END
FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]	
		INNER JOIN PendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
		INNER JOIN #PPC AS PCT
			ON	PPC.[PersonsID]				= PCT.[PersonsID]
			AND	PROD.[EmployerKey] 			= PCT.[ProductBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('14', '16', '18')	
AND		OPT.[OptOutFlag]					= 0
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16

/*************************************************************************
BUSINESS RULE
*************************************************************************/
/*
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'SSN'
EXEC sp_br_Chop_Field		 @intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'MiddleInitial', 1

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBorderFoodsC05Alliance401K', 'OriginalHireDate',	101

*/

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEBirthDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEHireDate',	101

exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EESalary'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEVoluntaryLifeCurrentVolume'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEVoluntaryLifeRequestedVolume'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEVoluntaryLifeAmtToBeUnderwritten'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'SPVoluntaryLifeCurrentVolume'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'SPVoluntaryLifeRequestedVolume'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'SPVoluntaryLifeAmtToBeUnderwritten'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'CHVoluntaryLifeCurrentVolume'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'CHVoluntaryLifeRequestedVolume'
exec sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'CHVoluntaryLifeAmtToBeUnderwritten'



/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
	END
	
/**********************************************************************************************	
		Error out any Pending Coverage Records with a non-approved app coverage record
		Update the AdditionalInformation with 'QLE Not Approved' so that when QLE event is 
		approved on the subsequent run track changes will mark this record as changed and 
		pull the record.
**********************************************************************************************/	
UPDATE	DO
SET		DO.[ErrorFlag] = 5,
		DO.[AdditionalInformation] = 'QLE Not Approved'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]	
		INNER JOIN PendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
		INNER JOIN AppPersonCoverageCampus AS APC
			ON  APC.[EmployersID] 			= PPC.[EmployersID]
			AND APC.[PersonsID]				= PPC.[PersonsID]	
			AND APC.[PersonsCoverageID]		= PPC.[PersonsCoverageID]
			AND	APC.[eeApprovalFlagID]		= 2
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID



/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END

/*************************************************************************
HEADER / TRAILER
*************************************************************************/


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


/*************************************************************************
	Clean Up
*************************************************************************/						
DROP TABLE #PPC
DROP TABLE #tblPendingEOI

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

