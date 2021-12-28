CREATE PROCEDURE stage.sp_JobLogic_Friedkin_S01_Pending_EOI_Coverage_ESO
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/09/2005

History:	Richard W Collins		12/19/2005		Per TD #807 (BAEDI), ITG #32800 modified to only pull PendingCoverage Information.
			
			Richard W Collins		01/06/2006		Per TD #904 (BAEDI), ITG #33476  Inclusion and Exclusion rule updated to exclude any 
													pending record when eeElectionTypeID = 16
			
			Richard W Collins		06/27/2006		Converted to DP.NET
			
			Thuy Bui				12/06/2006		TD #1793
													Jay Ross <jayross>, 12/5/2006:  
													It should not be adding termed records.  
													This applies to the CY and NY job.
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 80
SET		@intJobsID 			= 783
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Friedkin_S01_Pending_EOI_Coverage_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 80
	SET		@intJobsID 			= 783
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

DECLARE @tblPendingEOI Table
		(  
		PersonsID int,  
		PendingPersRecordID int,
		ProductBAFFCode varchar(20),
		OptionBAFFCode varchar(20)
		)
 

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Friedkin_S01_Pending_EOI_Coverage_ESO'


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
	Update EEVoluntaryLifeCurrentVolume
	TD #807, Modified Join to Coverage to use Pending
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
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('14')	
AND		OPT.[EmployerKey] 					IN ('1','2','3','4','5')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update EEVoluntaryLifeCurrentVolume', 1, -1, @@ERROR

	
/*************************************************************************
	Update SPVoluntaryLifeCurrentVolume
	TD #807, Modified Join to Coverage to use Pending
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
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('16')	
AND		OPT.[EmployerKey] 					IN ('1','2','3','4','5','6')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update SPVoluntaryLifeCurrentVolume', 1, -1, @@ERROR

	
/*************************************************************************
	Update CHVoluntaryLifeCurrentVolume
	TD #807, Modified Join to Coverage to use Pending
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
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('18')	
AND		OPT.[EmployerKey] 					IN ('1','2','3')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update CHVoluntaryLifeCurrentVolume', 1, -1, @@ERROR


/*************************************************************************
	Save PendingPersRecordID for the latest EOI Pending Record
*************************************************************************/

INSERT INTO @tblPendingEOI 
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


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Save PendingPersRecordID for the latest EOI Pending Record', 1, -1, @@ERROR	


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
		INNER JOIN @tblPendingEOI AS t
			ON	PPC.[PendingPersRecordID] 	= t.[PendingPersRecordID]
			AND PPC.[PersonsID]				= t.[PersonsID]
			AND	PROD.[EmployerKey] 			= t.[ProductBAFFCode]
			AND	OPT.[EmployerKey] 			= t.[OptionBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('14')	
AND		OPT.[EmployerKey] 					IN ('1','2','3','4','5')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update EEVoluntaryLifeRequestedVolume', 1, -1, @@ERROR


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
		INNER JOIN @tblPendingEOI AS t
			ON	PPC.[PendingPersRecordID] 	= t.[PendingPersRecordID]
			AND PPC.[PersonsID]				= t.[PersonsID]
			AND	PROD.[EmployerKey] 			= t.[ProductBAFFCode]
			AND	OPT.[EmployerKey] 			= t.[OptionBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('16')	
AND		OPT.[EmployerKey] 					IN ('1','2','3','4','5','6')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update SPVoluntaryLifeRequestedVolume', 1, -1, @@ERROR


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
		INNER JOIN @tblPendingEOI AS t
			ON	PPC.[PendingPersRecordID] 	= t.[PendingPersRecordID]
			AND PPC.[PersonsID]				= t.[PersonsID]
			AND	PROD.[EmployerKey] 			= t.[ProductBAFFCode]
			AND	OPT.[EmployerKey] 			= t.[OptionBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('18')	
AND		OPT.[EmployerKey] 					IN ('1','2','3')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update CHVoluntaryLifeRequestedVolume', 1, -1, @@ERROR

	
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


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update all EoluntaryLifeAmtToBeUnderwritten', 1, -1, @@ERROR
	

/*************************************************************************
	Set any Negative EEVoluntaryLifeAmtToBeUnderwritten, SPVoluntaryLifeAmtToBeUnderwritten Or CHVoluntaryLifeAmtToBeUnderwritten
	to Zero
*************************************************************************/
UPDATE	DO
SET		DO.[EEVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[EEVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set any Negative EEVoluntaryLifeAmtToBeUnderwritten to Zero', 1, -1, @@ERROR
	
UPDATE	DO
SET		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[SPVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set any Negative SPVoluntaryLifeAmtToBeUnderwritten to Zero', 1, -1, @@ERROR
	
UPDATE	DO
SET		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = '0'
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[CHVoluntaryLifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set any Negative CHVoluntaryLifeAmtToBeUnderwritten to Zero', 1, -1, @@ERROR

	
/*************************************************************************
	TD #807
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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set all EE Vol to zero if NULL', 1, -1, @@ERROR
	
UPDATE	DO
SET		DO.[SPVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[SPVoluntaryLifeCurrentVolume] = NULL,
		DO.[SPVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[SPVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set all SP Vol to zero if NULL', 1, -1, @@ERROR
	
UPDATE	DO
SET		DO.[CHVoluntaryLifeAmtToBeUnderwritten] = NULL,
		DO.[CHVoluntaryLifeCurrentVolume] = NULL,
		DO.[CHVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutFriedkinC01PendingEOICoverageESO DO
WHERE	Cast(DO.[CHVoluntaryLifeRequestedVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set all CH Vol to zero if NULL', 1, -1, @@ERROR


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEBirthDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEHireDate',	101

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EESalary'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEVoluntaryLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEVoluntaryLifeRequestedVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'EEVoluntaryLifeAmtToBeUnderwritten'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'SPVoluntaryLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'SPVoluntaryLifeRequestedVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'SPVoluntaryLifeAmtToBeUnderwritten'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'CHVoluntaryLifeCurrentVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'CHVoluntaryLifeRequestedVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutFriedkinC01PendingEOICoverageESO', 'CHVoluntaryLifeAmtToBeUnderwritten'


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

		
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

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
