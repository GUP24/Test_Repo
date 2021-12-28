CREATE PROCEDURE stage.sp_JobLogic_NISD_S02_Pending_EOI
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

Authors	:	Thuy Bui			08/31/2006

History:	Thuy Bui			09/26/2005		Nuchada Prypriroonrojn <nprypiroonrojn>, 9/26/2005: 
												Please make the following changes:
													1) field # 23 Salary Mode default to "1"
													2) Salary and Volume fields must be the whole dolloar amount - remove the last two digits. i.e. volume = $12,345.05, then send 12345.
													3) Only include active employees who have the volume in pending not EQ 0.00. If volume in pending = 0, then do not include in the file.
													4) If the volume in current table = 0.00, then send "0" in this field.
													The ISD has been updated.
			
			Thuy Bui			12/15/2005		TD #780
												Nuchada Prypriroonrojn <nprypiroonrojn>, 12/15/2005: 
												There is no Cov End Date on spec. Please do not send terms. The file 
												should only pull active employees.

			Thuy Bui			09/12/2006		TD #1609
												Per Andrew, send blank for 0 volume fields
												
			Thuy Bui			12/06/2006		TD #1955
												Andrew Perkins <aperkins>, 12/6/2006: 
												Thuy: Per our converstaion, please remove term logic from the S02 as we 
												do not want to see Terms. Thanks!
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 741
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_NISD_S02_Pending_EOI]	@intEmployersID, 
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

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 741
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_NISD_S02_Pending_EOI'

DECLARE	@intCampusEmployersID 	as int, 
		@intNextYearMode 		as int


SELECT	@intCampusEmployersID = [EmployersID]
FROM	camEmployers
WHERE	[EmployerKey] = CAST(@intEmployersID AS varchar)


SELECT	@intNextYearMode = [NextYearMode]
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		sp_dp_DataMover_camTables_PayYearLogic
*************************************************************************/
SET @varLogMsg = 'sp_dp_DataMover_camTables_PayYearLogic'

EXEC sp_dp_DataMover_camTables_PayYearLogic	@intCampusEmployersID, 
											@intJobsID, 
											@intNextYearMode


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
	Set EE Pending Volume
*************************************************************************/
SET @varLogMsg = 'Set EE Pending Volume'

UPDATE	DO
SET		[EEVoluntaryLifeRequestedVolume] = PC.[Volume]
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PendingPersCoverage50 PC	ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
											AND	PC.[ProofDocument] 	= 	'Evidence of Insurability'
											AND	ISNULL(PC.[Volume], 0)	> 	0.0
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'14'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Set EE Current Volume
*************************************************************************/
SET @varLogMsg = 'Set EE Current Volume'

UPDATE	DO
SET		[EEVoluntaryLifeCurrentVolume] = PC.[Volume]
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PersonCoverage50 PC		ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
											AND	ISNULL(PC.[Volume], 0)	> 	0.0
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'14'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Calculate EE Amount to be underwriten
*************************************************************************/
SET @varLogMsg = 'Set EE Amount to be underwriten'

UPDATE	DO
SET		[EEVoluntaryLifeAmttobeUnderwritten] = 
			CAST(
					CAST(ISNULL(DO.[EEVoluntaryLifeRequestedVolume], 0) as float) - 
					CAST(ISNULL(DO.[EEVoluntaryLifeCurrentVolume], 0) as float) 
					as varchar
				)
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[EEVoluntaryLifeRequestedVolume] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Set SP Pending Volume
*************************************************************************/
SET @varLogMsg = 'Set SP Pending Volume'

UPDATE	DO
SET		[SPVoluntaryLifeRequestedVolume] = PC.[Volume]
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PendingPersCoverage50 PC	ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
											AND	PC.[ProofDocument] 	= 	'Evidence of Insurability'
											AND	ISNULL(PC.[Volume], 0)	> 	0.0
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'16'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Set SP Current Volume
*************************************************************************/
SET @varLogMsg = 'Set SP Current Volume'

UPDATE	DO
SET		[SPVoluntaryLifeCurrentVolume] = PC.[Volume]
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PersonCoverage50 PC		ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
											AND	ISNULL(PC.[Volume], 0)	> 	0.0
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'16'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Calculate SP Amount to be underwriten
*************************************************************************/
SET @varLogMsg = 'Calculate SP Amount to be underwriten'

UPDATE	DO
SET		DO.[SPVoluntaryLifeAmttobeUnderwritten] = 
			CAST(
					CAST(ISNULL(DO.[SPVoluntaryLifeRequestedVolume], 0) as float) - 
					CAST(ISNULL(DO.[SPVoluntaryLifeCurrentVolume], 0) 	as float) 
						as varchar
					)
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[SPVoluntaryLifeRequestedVolume] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Set CH Pending Volume
*************************************************************************/
SET @varLogMsg = 'Set CH Pending Volume'

UPDATE	DO
SET		[CHVoluntaryLifeRequestedVolume] = PC.[Volume]
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PendingPersCoverage50 PC	ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
											AND	PC.[ProofDocument] 	= 	'Evidence of Insurability'
											AND	ISNULL(PC.[Volume], 0)	> 	0.0
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'18'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Set CH Current Volume
*************************************************************************/
SET @varLogMsg = 'Set CH Current Volume'

UPDATE	DO
SET		[CHVoluntaryLifeCurrentVolume] = PC.[Volume]
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
		INNER JOIN PersonCoverage50 PC		ON	DO.[mapJobsID] 		= 	PC.[mapJobsID]
											AND	DO.[PersonsID] 		= 	PC.[PersonsID]
		INNER JOIN camProducts AS PROD		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
											AND	ISNULL(PC.[Volume], 0)	> 	0.0
											AND PROD.[ProductsID] 	= 	PC.[ProductsID]
											AND	PROD.[EmployerKey] 	= 	'18'
		INNER JOIN camOptions AS OPT		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
											AND OPT.[ProductsID] 	= 	PC.[ProductsID]
											AND OPT.[OptionsID] 	= 	PC.[OptionsID]
											AND	OPT.[OptOutFlag] 	= 	0
WHERE 	DO.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Calculate CH Amount to be underwriten
*************************************************************************/
SET @varLogMsg = 'Calculate CH Amount to be underwriten'

UPDATE	DO
SET		DO.[CHVoluntaryLifeAmttobeUnderwritten] = 
			CAST(
					CAST(ISNULL(DO.[CHVoluntaryLifeRequestedVolume], 0) as float) - 
					CAST(ISNULL(DO.[CHVoluntaryLifeCurrentVolume], 0) 	as float) 
						as varchar
					)
FROM 	DataOutNorthsideC06PendingEOILifeUP DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[CHVoluntaryLifeRequestedVolume] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		/*
		
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		
		
		
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		*/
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
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEBirthDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEHireDate',	101


EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EESalary'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEVoluntaryLifeCurrentVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEVoluntaryLifeRequestedVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'EEVoluntaryLifeAmttobeUnderwritten'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'SPVoluntaryLifeCurrentVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'SPVoluntaryLifeRequestedVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'SPVoluntaryLifeAmttobeUnderwritten'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'CHVoluntaryLifeCurrentVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'CHVoluntaryLifeRequestedVolume'
EXEC [dbo].[sp_br_RoundToWholeNumber]	@intEmployersID, @intJobsID, 'DataOutNorthsideC06PendingEOILifeUP', 'CHVoluntaryLifeAmttobeUnderwritten'


/***********************************************************
		EEVoluntaryLifeCurrentVolume
		3) Only include active employees who have the volume in pending not EQ 0.00. 
		If volume in pending = 0, then do not include in the file.
***********************************************************/
SET @varLogMsg = 'If volume in pending = 0, then do not include in the file.'

UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST([EEVoluntaryLifeRequestedVolume] AS decimal(18, 2)) = CAST(0 AS decimal(18, 2))


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		EEVoluntaryLifeCurrentVolume
***********************************************************/
SET @varLogMsg = 'Set zero EEVoluntaryLifeCurrentVolume to NULL'

UPDATE	DO
SET		[EEVoluntaryLifeCurrentVolume] = 
			CASE
				WHEN CAST(ISNULL([EEVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2)) THEN NULL
				ELSE ISNULL([EEVoluntaryLifeCurrentVolume], '0')
			END
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		EEVoluntaryLifeRequestedVolume
***********************************************************/
SET @varLogMsg = 'Set zero EEVoluntaryLifeRequestedVolume to NULL'

UPDATE	DO
SET		[EEVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST(ISNULL([EEVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2))


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		EEVoluntaryLifeAmttobeUnderwritten
***********************************************************/
SET @varLogMsg = 'Set zero EEVoluntaryLifeAmttobeUnderwritten to NULL'

UPDATE	DO
SET		[EEVoluntaryLifeAmttobeUnderwritten] = 
			CASE
				WHEN CAST(ISNULL([EEVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2)) THEN NULL
				ELSE ISNULL([EEVoluntaryLifeAmttobeUnderwritten], '0')
			END
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		SPVoluntaryLifeCurrentVolume
***********************************************************/
SET @varLogMsg = 'Set zero SPVoluntaryLifeCurrentVolume to NULL'

UPDATE	DO
SET		[SPVoluntaryLifeCurrentVolume] = 
			CASE
				WHEN CAST(ISNULL([SPVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2)) THEN NULL
				ELSE ISNULL([SPVoluntaryLifeCurrentVolume], '0')
			END
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		SPVoluntaryLifeRequestedVolume
***********************************************************/
SET @varLogMsg = 'Set zero SPVoluntaryLifeRequestedVolume to NULL'

UPDATE	DO
SET		[SPVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST(ISNULL([SPVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2))


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		SPVoluntaryLifeAmttobeUnderwritten
***********************************************************/
SET @varLogMsg = 'Set zero SPVoluntaryLifeAmttobeUnderwritten to NULL'

UPDATE	DO
SET		[SPVoluntaryLifeAmttobeUnderwritten] = 
			CASE
				WHEN CAST(ISNULL([SPVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2)) THEN NULL
				ELSE ISNULL([SPVoluntaryLifeAmttobeUnderwritten], '0')
			END
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		CHVoluntaryLifeCurrentVolume
***********************************************************/
SET @varLogMsg = 'Set zero CHVoluntaryLifeCurrentVolume to NULL'

UPDATE	DO
SET		[CHVoluntaryLifeCurrentVolume] = 
			CASE
				WHEN CAST(ISNULL([CHVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2)) THEN NULL
				ELSE ISNULL([CHVoluntaryLifeCurrentVolume], '0')
			END
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		CHVoluntaryLifeRequestedVolume
***********************************************************/
SET @varLogMsg = 'Set zero CHVoluntaryLifeRequestedVolume to NULL'

UPDATE	DO
SET		[CHVoluntaryLifeRequestedVolume] = NULL
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID
AND		CAST(ISNULL([CHVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2))


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		CHVoluntaryLifeAmttobeUnderwritten
***********************************************************/
SET @varLogMsg = 'Set zero CHVoluntaryLifeAmttobeUnderwritten to NULL'

UPDATE	DO
SET		[CHVoluntaryLifeAmttobeUnderwritten] = 
			CASE
				WHEN CAST(ISNULL([CHVoluntaryLifeRequestedVolume], 0) AS decimal(18, 2)) = CAST(0 AS decimal(18, 2)) THEN NULL
				ELSE ISNULL([CHVoluntaryLifeAmttobeUnderwritten], '0')
			END
FROM	DataOutNorthsideC06PendingEOILifeUP AS DO
WHERE	[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
