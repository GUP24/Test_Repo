CREATE PROCEDURE stage.sp_JobLogic_PitneyBowes_S01_ESO
	( 
		@intEmployersID  	as int, 
		@intJobsID    		as int, 
		@intLogLoadID  		as int, 
		@intTestMode  		as int, 
		@intAuditMode  		as int, 
		@intTrackChanges 	as int 
	) 

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data
			feed from Pitney Bowes Pending EOI in Campus to ESO

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala		04/24/2007	
			
History:	Gopala		11/15/2007		Modified: TD #2558
										Corrected logic to update null amounts using the Archive.

			Gopala		12/05/2007		Modified: TD #2558
										Changed logic to use Product 15 instead of 14.
										
			Gopala		05/09/2008		Modified: TD #2992
										Corrected logic to update null amounts using the Archive
										(VoluntaryLifeAmtToBeUnderwritten)

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 101
SET		@intJobsID 			= 1044
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_PitneyBowes_S01_ESO]	@intEmployersID, 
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

DECLARE @tblPendingEOI Table( 
								PersonsID 			int, 
								PendingPersRecordID int,
								ProductBAFFCode 	varchar(20),
								OptionBAFFCode 		varchar(20)
								)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 101
	SET		@intJobsID 			= 1044
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_PitneyBowes_S01_ESO'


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
AND		PROD.[EmployerKey] 					IN ('15')	
AND		OPT.[EmployerKey] 					IN ('1','2','3','4','5','6')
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
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('16')	
AND		OPT.[EmployerKey] 					IN ('1','2')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16

/*************************************************************************
	Update CHVoluntaryLifeCurrentVolume
	TD #1316 - Add Product 18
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
AND		OPT.[EmployerKey] 					IN ('1')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16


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
AND		PROD.[EmployerKey] 					in ('15', '16', '18')
AND		PPC.[eeElectionTypeID] 				!= 16
GROUP BY
		PersonsID, PROD.[EmployerKey],OPT.[EmployerKey]
		
		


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
AND		PROD.[EmployerKey] 					IN ('15')	
AND		OPT.[EmployerKey] 					IN ('1','2','3','4','5','6')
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
		INNER JOIN @tblPendingEOI AS t
			ON	PPC.[PendingPersRecordID] 	= t.[PendingPersRecordID]
			AND PPC.[PersonsID]				= t.[PersonsID]
			AND	PROD.[EmployerKey] 			= t.[ProductBAFFCode]
			AND	OPT.[EmployerKey] 			= t.[OptionBAFFCode]
WHERE	P.[mapJobsID] 						= @intJobsID 
AND 	EL.[LocationFlag] 					= 0
AND		PROD.[EmployerKey] 					IN ('16')	
AND		OPT.[EmployerKey] 					IN ('1','2')
AND		P.[eePersonStatusID] 				= 14
AND		PPC.[eeElectionTypeID] 				!= 16



/*************************************************************************
	Update CHVoluntaryLifeRequestedVolume
	TD #1316 - Add Product 18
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
	
	TD #1316 - Add Product 18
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

/*********************************************
		If records not in PendingPersCoverage50
		then add Amounts back from Archive so
		they don't show up as track changes.
*********************************************/
--TD #2558
		UPDATE	DO
		SET		EEVoluntaryLifeCurrentVolume = 	CASE 
											WHEN DO.[EEVoluntaryLifeCurrentVolume] IS NULL 
												THEN ADO.[EEVoluntaryLifeCurrentVolume]
											ELSE DO.[EEVoluntaryLifeCurrentVolume]
										END,
				SPVoluntaryLifeCurrentVolume = 	CASE 
											WHEN DO.[SPVoluntaryLifeCurrentVolume] IS NULL 
												THEN ADO.[SPVoluntaryLifeCurrentVolume]
											ELSE DO.[SPVoluntaryLifeCurrentVolume] 
										END,
				CHVoluntaryLifeCurrentVolume = 	CASE 
											WHEN DO.[CHVoluntaryLifeCurrentVolume] IS NULL 
												THEN ADO.[CHVoluntaryLifeCurrentVolume]
											ELSE DO.[CHVoluntaryLifeCurrentVolume]
										END,
				EEVoluntaryLifeRequestedVolume = 	CASE 
											WHEN DO.[EEVoluntaryLifeRequestedVolume] IS NULL 
												THEN ADO.[EEVoluntaryLifeRequestedVolume]
											ELSE DO.[EEVoluntaryLifeRequestedVolume] 
										END,
				SPVoluntaryLifeRequestedVolume = 	CASE 
											WHEN DO.[SPVoluntaryLifeRequestedVolume] IS NULL 
												THEN ADO.[SPVoluntaryLifeRequestedVolume]
											ELSE DO.[SPVoluntaryLifeRequestedVolume]
										END,
				CHVoluntaryLifeRequestedVolume = 	CASE 
											WHEN DO.[CHVoluntaryLifeRequestedVolume] IS NULL 
												THEN ADO.[CHVoluntaryLifeRequestedVolume]
											ELSE DO.[CHVoluntaryLifeRequestedVolume]
										END,
-- TD #2992
				EEVoluntaryLifeAmtToBeUnderwritten = 	CASE 
											WHEN DO.[EEVoluntaryLifeAmtToBeUnderwritten] IS NULL 
												THEN ADO.[EEVoluntaryLifeAmtToBeUnderwritten]
											ELSE DO.[EEVoluntaryLifeAmtToBeUnderwritten] 
										END,
				SPVoluntaryLifeAmtToBeUnderwritten = 	CASE 
											WHEN DO.[SPVoluntaryLifeAmtToBeUnderwritten] IS NULL 
												THEN ADO.[SPVoluntaryLifeAmtToBeUnderwritten]
											ELSE DO.[SPVoluntaryLifeAmtToBeUnderwritten]
										END,
				CHVoluntaryLifeAmtToBeUnderwritten = 	CASE 
											WHEN DO.[CHVoluntaryLifeAmtToBeUnderwritten] IS NULL 
												THEN ADO.[CHVoluntaryLifeAmtToBeUnderwritten]
											ELSE DO.[CHVoluntaryLifeAmtToBeUnderwritten]
										END
--
		FROM 	DataOutFriedkinC01PendingEOICoverageESO DO
		INNER JOIN ArchiveDataOutFriedkinC01PendingEOICoverageESO AS ADO
			ON	DO.[mapJobsID]				= ADO.[mapJobsID]
			AND DO.[mapEmployersID] 		= ADO.[mapEmployersID]
			AND DO.[PersonsID]				= ADO.[PersonsID]
		WHERE	DO.[mapJobsID] 						= @intJobsID 
	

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

		
		/*********************************************
			Mark Product Specific Action Flags
		*********************************************/
		SET @varLogMsg = 'Mark Product Specific Action Flags'

		-- Product 14  EE Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag14',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 14,					-- CompareChanges 
													@intFileFormatsID		= 706,					-- mapFileFormatsID 
													@intTablesID			= 595,					-- mapTablesID	
													@intAddBackTerm			= 0

		-- Product 16  SP Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag16',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 16,					-- CompareChanges 
													@intFileFormatsID		= 706,					-- mapFileFormatsID 
													@intTablesID			= 595,					-- mapTablesID	
													@intAddBackTerm			= 0

		-- Product 18  CH Life
		EXEC sp_Change_Mark_New_Records_Per_Product @intEmployersID, 
													@intJobsID, 
													@varActionFlagFieldName = 'ActionFlag18',		-- ActionFlag field Name
													@intCompareChangesFlag 	= 18,					-- CompareChanges 
													@intFileFormatsID		= 706,					-- mapFileFormatsID 
													@intTablesID			= 595,					-- mapTablesID	
													@intAddBackTerm			= 0							

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



		/**********************************************************************************************	
				Set ActionFlag if any of the Product Specific ActionFlags are set
		**********************************************************************************************/
		UPDATE	DO
		SET		[ActionFlag] = 'C'
		FROM	DataOutFriedkinC01PendingEOICoverageESO DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		(
					DO.[ActionFlag14] IS NOT NULL OR 
					DO.[ActionFlag16] IS NOT NULL OR
					DO.[ActionFlag18] IS NOT NULL
				)
		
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
		SET @varLogMsg = 'Track Changes Logic'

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
