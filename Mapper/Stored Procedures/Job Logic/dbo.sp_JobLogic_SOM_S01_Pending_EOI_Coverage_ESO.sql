CREATE PROCEDURE stage.sp_JobLogic_SOM_S01_Pending_EOI_Coverage_ESO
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed 
			from State of Michigan to ESO for Pending EOI Coverages

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		03/06/2006

History:	Richard W Collins		03/06/2006		Created		TD #1102 (BAEDI), ITG #35524

			Richard W Collins		06/13/2006		Modified	TD #1409 (BAEDI), ITG #38250
			Converted to DP.NET
			Added logic to error out any records with coverage end dates
			
			Richard W Collins		06/28/2006		Modified	TD #1455 (BAEDI), ITG #38250		
			Added logic to error out change records where Emp is approved but spouse is 
			still waiting approval.  We do not want to resent records for the spouse in 
			these cases.  I have modified the change logic to show only changes when the
			current EOI is not null for Employee, Spouse and Child records using CE, CS and CC
			in the ChangeFlag field.
			
			Richard W Collins		07/24/2006		Modified	TD #922 (BAEDI), ITG #39198
			Removed call to ZeroPad
			
			Richard W Collins		07/25/2006		Modified	TD #1528 (BAEDI), ITG #39198
			Removed Flag to add-back terms from Archive as this is not required.
	
			

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 86
SET		@intJobsID 			= 859
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SOM_S01_Pending_EOI_Coverage_ESO]	@intEmployersID, 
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


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 86
	SET		@intJobsID 			= 859
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SOM_S01_Pending_EOI_Coverage_ESO'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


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
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Use only the most recently (by Assignment Date and Product)
	Pending Coverage Record
*************************************************************************/
SET @varLogMsg = 'Populate #PPC'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


		
/*************************************************************************
	Update EEVoluntaryLifeCurrentVolume
*************************************************************************/
SET @varLogMsg = 'Populate EEVoluntaryLifeCurrentVolume'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	Update SPVoluntaryLifeCurrentVolume
*************************************************************************/
SET @varLogMsg = 'Populate SPVoluntaryLifeCurrentVolume'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
/*************************************************************************
	Update CHVoluntaryLifeCurrentVolume
*************************************************************************/
SET @varLogMsg = 'Populate CHVoluntaryLifeCurrentVolume'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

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
SET @varLogMsg = 'Populate #tblPendingEOI'
 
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	Update EEVoluntaryLifeRequestedVolume
*************************************************************************/
SET @varLogMsg = 'Update EEVoluntaryLifeRequestedVolume'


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Update SPVoluntaryLifeRequestedVolume
*************************************************************************/
SET @varLogMsg = 'Update SPVoluntaryLifeRequestedVolume'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Update CHVoluntaryLifeRequestedVolume
*************************************************************************/
SET @varLogMsg = 'Update CHVoluntaryLifeRequestedVolume'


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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/*************************************************************************
	Update 	EEVoluntaryLifeAmtToBeUnderwritten
			SPVoluntaryLifeAmtToBeUnderwritten			
			CHVoluntaryLifeAmtToBeUnderwritten
*************************************************************************/

SET @varLogMsg = 'Calc All VoluntaryLifeAmtToBeUnderwritten Volumes'

UPDATE	DO
SET		DO.[EEVoluntaryLifeAmtToBeUnderwritten] = Cast(Cast(DO.[EEVoluntaryLifeRequestedVolume] as Decimal(18,2)) - Cast(DO.[EEVoluntaryLifeCurrentVolume] as Decimal(18,2)) as varchar),
		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = Cast(Cast(DO.[SPVoluntaryLifeRequestedVolume] as Decimal(18,2)) - Cast(DO.[SPVoluntaryLifeCurrentVolume] as Decimal(18,2)) as varchar),
		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = Cast(Cast(DO.[CHVoluntaryLifeRequestedVolume] as Decimal(18,2)) - Cast(DO.[CHVoluntaryLifeCurrentVolume] as Decimal(18,2)) as varchar)
FROM	DataOutFriedkinC01PendingEOICoverageESO	 DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	Set any Negative EEVoluntaryLifeAmtToBeUnderwritten, SPVoluntaryLifeAmtToBeUnderwritten Or CHVoluntaryLifeAmtToBeUnderwritten
	to Zero
*************************************************************************/
SET @varLogMsg = 'Negative EE Volumes to Zero'

UPDATE	DO
SET		DO.[EEVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[EEVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Negative SP Volumes to Zero'

UPDATE	DO
SET		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[SPVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	
SET @varLogMsg = 'Negative CH Volumes to Zero'	
	
UPDATE	DO
SET		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[CHVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
/*************************************************************************
	Update Current Volume, Requested Volume and Amt to be underwritten to
	NULLs if Requested Volume is zero
*************************************************************************/
SET @varLogMsg = 'Update EE Volumes'

UPDATE	DO
SET		DO.[EEVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[EEVoluntaryLifeCurrentVolume] = NULL,
		DO.[EEVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[EEVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Update SP Volumes'

UPDATE	DO
SET		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[SPVoluntaryLifeCurrentVolume] = NULL,
		DO.[SPVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[SPVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
SET @varLogMsg = 'Update CH Volumes'

UPDATE	DO
SET		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[CHVoluntaryLifeCurrentVolume] = NULL,
		DO.[CHVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[CHVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	Update Event Indicator
*************************************************************************/
SET @varLogMsg = 'Update Event Indicator'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'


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


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999


		*/
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
/**********************************************************************************************	
		Error out any Pending Coverage Records with a non-approved app coverage record
		Update the AdditionalInformation with 'QLE Not Approved' so that when QLE event is 
		approved on the subsequent run track changes will mark this record as changed and 
		pull the record.
**********************************************************************************************/	
SET @varLogMsg = 'Mark ErrorFlag 5'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
/**********************************************************************************************	
		TD #1409
		
		Error out any Records with a coverage end date in any of the following:
		* AppPersonCoverage (up to 60 days in the future)
		* PendingPersonCoverage
		
		-- Product 14
**********************************************************************************************/	
SET @varLogMsg = 'Product 14 Error out any Records with a coverage end date TD 1409'

UPDATE	DO
SET		DO.[ErrorFlag] = 6
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]	
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
			AND PPC.[CoverageEndDate]		IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'14'
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SPVoluntaryLifeAmtToBeUnderwritten] IS NOT NULL
AND		DO.[SPVoluntaryLifeCurrentVolume] IS NOT NULL
AND		DO.[SPVoluntaryLifeRequestedVolume] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
/**********************************************************************************************	
		TD #1409
		
		Error out any Records with a coverage end date in any of the following:
		* AppPersonCoverage (up to 60 days in the future)
		* PendingPersonCoverage
		
		-- Product 16
**********************************************************************************************/	
SET @varLogMsg = 'Product 16 Error out any Records with a coverage end date TD 1409'

UPDATE	DO
SET		DO.[ErrorFlag] = 6
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]	
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
			AND PPC.[CoverageEndDate]		IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'16'
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SPVoluntaryLifeAmtToBeUnderwritten] IS NOT NULL
AND		DO.[SPVoluntaryLifeCurrentVolume] IS NOT NULL
AND		DO.[SPVoluntaryLifeRequestedVolume] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/**********************************************************************************************	
		TD #1409
		
		Error out any Records with a coverage end date in any of the following:
		* AppPersonCoverage (up to 60 days in the future)
		* PendingPersonCoverage
		
		-- Product 18
**********************************************************************************************/	
SET @varLogMsg = 'Product 18 Error out any Records with a coverage end date TD 1409'

UPDATE	DO
SET		DO.[ErrorFlag] = 8
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN Persons50 AS P
			ON	DO.[mapJobsID] 				= P.[mapJobsID]
			AND	DO.[PersonsID] 				= P.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON  EL.[EmployersID] 			= P.[EmployersID]
			AND EL.[EmployersLocationID] 	= P.[EmployersLocationID]	
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PPC
			ON  PPC.[EmployersID] 			= P.[EmployersID]
			AND PPC.[PersonsID]				= P.[PersonsID]
			AND PPC.[CoverageEndDate]		IS NOT NULL
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
			AND	PROD.[EmployerKey]			=	'18'
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CHVoluntaryLifeAmtToBeUnderwritten] IS NOT NULL
AND		DO.[CHVoluntaryLifeCurrentVolume] IS NOT NULL
AND		DO.[CHVoluntaryLifeRequestedVolume] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/**********************************************************************************************	
		TD #1455
		
		Show changed records on non-null only
		
		-- Employees
**********************************************************************************************/	
SET @varLogMsg = 'EE - Show changed records on non-null only'

UPDATE	DO
SET		DO.[ActionFlag] = 'CE'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN ArchiveDataOutFriedkinC01PendingEOICoverageESO ADO
			ON		ADO.[mapJobsID] = DO.[mapJobsID]
			AND		ADO.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EEVoluntaryLifeCurrentVolume] IS NOT NULL
AND		DO.[EEVoluntaryLifeRequestedVolume] IS NOT NULL
AND		DO.[EEVoluntaryLifeAmtToBeUnderwritten] IS NOT NULL
AND		
	(
			ISNULL(DO.[EEVoluntaryLifeCurrentVolume],'0') != ISNULL(ADO.[EEVoluntaryLifeCurrentVolume] ,'0')
		OR
			ISNULL(DO.[EEVoluntaryLifeRequestedVolume],'0') != ISNULL(ADO.[EEVoluntaryLifeRequestedVolume] ,'0')
		OR
			ISNULL(DO.[EEVoluntaryLifeAmtToBeUnderwritten],'0') != ISNULL(ADO.[EEVoluntaryLifeAmtToBeUnderwritten] ,'0')
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'SP - Show changed records on non-null only'

UPDATE	DO
SET		DO.[ActionFlag] = 'CS'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN ArchiveDataOutFriedkinC01PendingEOICoverageESO ADO
			ON		ADO.[mapJobsID] = DO.[mapJobsID]
			AND		ADO.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SPVoluntaryLifeCurrentVolume] IS NOT NULL
AND		DO.[SPVoluntaryLifeRequestedVolume] IS NOT NULL
AND		DO.[SPVoluntaryLifeAmtToBeUnderwritten] IS NOT NULL
AND		
	(
			ISNULL(DO.[SPVoluntaryLifeCurrentVolume],'0') != ISNULL(ADO.[SPVoluntaryLifeCurrentVolume] ,'0')
		OR
			ISNULL(DO.[SPVoluntaryLifeRequestedVolume],'0') != ISNULL(ADO.[SPVoluntaryLifeRequestedVolume] ,'0')
		OR
			ISNULL(DO.[SPVoluntaryLifeAmtToBeUnderwritten],'0') != ISNULL(ADO.[SPVoluntaryLifeAmtToBeUnderwritten] ,'0')
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'CH - Show changed records on non-null only'


UPDATE	DO
SET		DO.[ActionFlag] = 'CC'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN ArchiveDataOutFriedkinC01PendingEOICoverageESO ADO
			ON		ADO.[mapJobsID] = DO.[mapJobsID]
			AND		ADO.[PersonsID] = DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CHVoluntaryLifeCurrentVolume] IS NOT NULL
AND		DO.[CHVoluntaryLifeRequestedVolume] IS NOT NULL
AND		DO.[CHVoluntaryLifeAmtToBeUnderwritten] IS NOT NULL
AND		
	(
			ISNULL(DO.[CHVoluntaryLifeCurrentVolume],'0') != ISNULL(ADO.[CHVoluntaryLifeCurrentVolume] ,'0')
		OR
			ISNULL(DO.[CHVoluntaryLifeRequestedVolume],'0') != ISNULL(ADO.[CHVoluntaryLifeRequestedVolume] ,'0')
		OR
			ISNULL(DO.[CHVoluntaryLifeAmtToBeUnderwritten],'0') != ISNULL(ADO.[CHVoluntaryLifeAmtToBeUnderwritten] ,'0')
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/
/*************************************************************************
HEADER / TRAILER
*************************************************************************/




RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
