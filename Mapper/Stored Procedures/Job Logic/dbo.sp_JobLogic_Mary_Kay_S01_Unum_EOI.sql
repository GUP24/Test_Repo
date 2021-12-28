CREATE PROCEDURE stage.sp_JobLogic_Mary_Kay_S01_Unum_EOI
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
Purpose :	This Proc will run Job specific logic for the Proprietary
			data feed from Mary Kay to Unum ESO for Pending EOI

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Nathan Johnson			10/05/2004		Created
	
History:	Thuy Bui				05/04/2005		Modified
			Per td #3859 & 3891
				Thuy Bui <tbui>, 5/4/2005:  
				Connie, per our conversation, you will update the ISD:
				1) If the requested volume for EE changed but Spouse & Child did not, do not send the change record. The same is for Spouse requested volume changed but EE & Child did not and Child requested volume changed but EE & Spouse did not.
				2) If all requested volume for EE, Spouse, & Child are null, do not send the record.
				I'll implement the code change and pull test file from production to test.
				
			Richard W Collins		06/29/2006		Modified	
			Converted to DP.NET
			
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 65
SET		@intJobsID 			= 556
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Mary_Kay_S01_Unum_EOI]	@intEmployersID, 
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

	SET 	@intEmployersID		= 65
	SET		@intJobsID 			= 556
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Mary_Kay_S01_Unum_EOI'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'CLIENT SPECIFIC TABLES'

EXEC sp_DATAOUT_Mary_Kay_C01_EOI	@intEmployersID, 
									@intJobsID, 
									@intLogLoadID	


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
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'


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
	


/******************************************************************
		Logic for approvals/rejections
		
		For records that have already been sent on the file:
		
		For records with EOI pending for 3 plans:
		If the EE Voluntary Life Requested Volume (field 28) goes to NULL and the Spouse & Child Life Requested Volumes 
		(fields 38 & 41) do not change, then do not send another record.
		
		If the Spouse Life Requested Volume (field 38) goes to NULL and the EE & Child Life Requested Volumes 
		(fields 28 & 41) do not change, then do not send another record.
		
		If the Child Life Requested Volume (field 41) goes to NULL and the EE & Spouse Life Requested Volumes 
		(fields 28 & 38) do not change, then do not send another record.

		If all 3 Requested Volumes go to NULL, then do not send another record.
		
		For records with EOI pending for 2 plans:
		If the one of the Requested Volumes goes to null and the other Request Volume does not change, then do not send 
		another record.

		If all the Requested Volumes go to NULL, then do not send another record
		
		For records with EOI pending for 1 plan:
		If the one Requested Volume goes to NULL, then do not send another record.
		
		In future, if one or more Requested Volumes do not change (a.k.a. they are still pending), and a new pending 
		record is created for the other Life plan, then send a new record with for the new pending life plan information.  But do not include the other unchanged pending information because that information has already been sent on a previous file.
*******************************************************************/


/******************************************************************
		For records with EOI pending for 3 plans:
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 1
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[SPLifeReqVolume] 		IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 		IS NOT NULL
															AND	(
																		ISNULL(ADO.[EEVolLifeReqVolume], '')	!=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[SPLifeReqVolume], '')		=	ISNULL(DO.[SPLifeReqVolume], '')
																	AND ISNULL(ADO.[CHLifeReqVolume], '')		=	ISNULL(DO.[CHLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NULL
AND		DO.[SPLifeReqVolume] IS NOT NULL
AND		DO.[CHLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[ErrorFlag]	= 2
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[SPLifeReqVolume] 		IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 		IS NOT NULL
															AND	(
																		ISNULL(ADO.[EEVolLifeReqVolume], '')	=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[SPLifeReqVolume], '')		=	ISNULL(DO.[SPLifeReqVolume], '')
																	AND	ISNULL(ADO.[CHLifeReqVolume], '')		!=	ISNULL(DO.[CHLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NOT NULL
AND		DO.[SPLifeReqVolume] IS NOT NULL
AND		DO.[CHLifeReqVolume] IS NULL


UPDATE	DO
SET		[ErrorFlag]	= 3
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[SPLifeReqVolume] 		IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 		IS NOT NULL
															AND	(
																		ISNULL(ADO.[EEVolLifeReqVolume], '')	=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[SPLifeReqVolume], '')		!=	ISNULL(DO.[SPLifeReqVolume], '')
																	AND	ISNULL(ADO.[CHLifeReqVolume], '')		=	ISNULL(DO.[CHLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NOT NULL
AND		DO.[SPLifeReqVolume] IS NULL
AND		DO.[CHLifeReqVolume] IS NOT NULL


/******************************************************************
		For records with EOI pending for 2 plans:
		If the one of the Requested Volumes goes to null and the other Request Volume does not change, then do not send 
		another record.
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 4
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[SPLifeReqVolume] 		IS NOT NULL
															AND	(
																		ISNULL(ADO.[EEVolLifeReqVolume], '')	!=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[SPLifeReqVolume], '')		=	ISNULL(DO.[SPLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NULL
AND		DO.[SPLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[ErrorFlag]	= 5
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[SPLifeReqVolume] 		IS NOT NULL
															AND	(
																		ISNULL(ADO.[EEVolLifeReqVolume], '')	=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[SPLifeReqVolume], '')		!=	ISNULL(DO.[CHLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NOT NULL
AND		DO.[SPLifeReqVolume] IS NULL


UPDATE	DO
SET		[ErrorFlag]	= 6
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 		IS NOT NULL
															AND	(
																		ISNULL(ADO.[EEVolLifeReqVolume], '')	!=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[CHLifeReqVolume], '')		=	ISNULL(DO.[SPLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NULL
AND		DO.[CHLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[ErrorFlag]	= 7
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 		IS NOT NULL
															AND	(
																		ISNULL(ADO.[EEVolLifeReqVolume], '')	=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[CHLifeReqVolume], '')		!=	ISNULL(DO.[CHLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NOT NULL
AND		DO.[CHLifeReqVolume] IS NULL


UPDATE	DO
SET		[ErrorFlag]	= 8
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
															AND	ADO.[MapperID]			=	DO.[MapperID]
															AND	ADO.[SPLifeReqVolume]	IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 	IS NOT NULL
															AND	(
																		ISNULL(ADO.[SPLifeReqVolume], '')	!=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[CHLifeReqVolume], '')	=	ISNULL(DO.[SPLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[SPLifeReqVolume]	IS NULL
AND		DO.[CHLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[ErrorFlag]	= 9
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
															AND	ADO.[MapperID]			=	DO.[MapperID]
															AND	ADO.[SPLifeReqVolume]	IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 	IS NOT NULL
															AND	(
																		ISNULL(ADO.[SPLifeReqVolume], '')	=	ISNULL(DO.[EEVolLifeReqVolume], '')
																	AND	ISNULL(ADO.[CHLifeReqVolume], '')	!=	ISNULL(DO.[CHLifeReqVolume], '')
																)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[SPLifeReqVolume]	IS NOT NULL
AND		DO.[CHLifeReqVolume] IS NULL


/******************************************************************
		For records with EOI pending for 1 plans:
		If the one Requested Volume goes to NULL, then do not send another record.
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 10
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NOT NULL
															AND	ADO.[SPLifeReqVolume]		IS NULL
															AND	ADO.[CHLifeReqVolume] 		IS NULL
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NULL
AND		DO.[SPLifeReqVolume]	IS NULL
AND		DO.[CHLifeReqVolume] 	IS NULL


UPDATE	DO
SET		[ErrorFlag]	= 11
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NULL
															AND	ADO.[SPLifeReqVolume]		IS NOT NULL
															AND	ADO.[CHLifeReqVolume] 		IS NULL
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NULL
AND		DO.[SPLifeReqVolume]	IS NULL
AND		DO.[CHLifeReqVolume] 	IS NULL


UPDATE	DO
SET		[ErrorFlag]	= 12
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	ON	ADO.[mapJobsID]				=	DO.[mapJobsID]
															AND	ADO.[MapperID]				=	DO.[MapperID]
															AND	ADO.[EEVolLifeReqVolume]	IS NULL
															AND	ADO.[SPLifeReqVolume]		IS NULL
															AND	ADO.[CHLifeReqVolume] 		IS NOT NULL
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		ISNULL(DO.[ActionFlag], '') = 'C'
AND		DO.[EEVolLifeReqVolume]	IS NULL
AND		DO.[SPLifeReqVolume]	IS NULL
AND		DO.[CHLifeReqVolume] 	IS NULL


/*************************************************************************
		In future, if one or more Requested Volumes do not change (a.k.a. they are still pending), 
		and a new pending record is created for the other Life plan, then send a new record with 
		for the new pending life plan information.  But do not include the other unchanged pending 
		information because that information has already been sent on a previous file.
		
		Get the mapFileloadLogID to compare against history later
*************************************************************************/
DECLARE	@imapFileloadLogID_Last	int


SELECT	@imapFileloadLogID_Last = MAX([mapFileloadLogID])
FROM	ArchiveDataOutMaryKayC01UnumEOI
WHERE	[mapJobsID] = @intJobsID


/******************************************************************
		Log the Changes
*******************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1
							
							
/*************************************************************************
		In future, if one or more Requested Volumes do not change (a.k.a. they are still pending), 
		and a new pending record is created for the other Life plan, then send a new record with 
		for the new pending life plan information.  But do not include the other unchanged pending 
		information because that information has already been sent on a previous file.
*************************************************************************/
UPDATE	DO
SET		[EEVolLifeCurrentVolume]	=	NULL,
		[EEVolLifeReqVolume]		= 	NULL,
		[EEVolLifeAmtUnderwrite]	=	NULL
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO	
			ON	ADO.[mapFileloadLogID]					=	@imapFileloadLogID_Last
			AND	ADO.[mapJobsID]							=	DO.[mapJobsID]
			AND	ADO.[MapperID]							=	DO.[MapperID]
			AND	ISNULL(ADO.[EEVolLifeReqVolume], '')	=	ISNULL(DO.[EEVolLifeReqVolume], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EEVolLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[SPLifeCurrentVolume]	= 	NULL,
		[SPLifeReqVolume]		=	NULL,
		[SPLifeAmtUnderwrite]	=	NULL
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOI AS ADO
			ON	ADO.[mapFileloadLogID]					=	@imapFileloadLogID_Last
			AND	ADO.[mapJobsID]							=	DO.[mapJobsID]
			AND	ADO.[MapperID]							=	DO.[MapperID]
			AND	ISNULL(ADO.[SPLifeReqVolume], '')		=	ISNULL(DO.[SPLifeReqVolume], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SPLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[CHLifeCurrentVolume]	= 	NULL,
		[CHLifeReqVolume]		=	NULL,
		[CHLifeAmtUnderwrite]	=	NULL
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOIHistory AS ADO
			ON	ADO.[mapFileloadLogID]					=	@imapFileloadLogID_Last
			AND	ADO.[mapJobsID]							=	DO.[mapJobsID]
			AND	ADO.[MapperID]							=	DO.[MapperID]
			AND	ISNULL(ADO.[CHLifeReqVolume], '')		=	ISNULL(DO.[CHLifeReqVolume], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CHLifeReqVolume] IS NOT NULL


/******************************************************************
		If all 3 Requested volumes are null, don't send
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag]	= 4
FROM	DataOutMaryKayC01UnumEOI AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EEVolLifeReqVolume] IS NULL
AND		DO.[SPLifeReqVolume] IS NULL
AND		DO.[CHLifeReqVolume] IS NULL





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
