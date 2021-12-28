create procedure stage.sp_Interface_Mary_Kay_C01_EOI
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a Mary Kay C01 pull.

Inputs  :   EmployersID, 
			JobID
		
Returns :   None

History:	Nathan Johnson		10/05/2004	Created

			Thuy Bui			05/04/2005	Per td #3859 & 3891
											Thuy Bui <tbui>, 5/4/2005:
											Connie, per our conversation, you will update the ISD:
											1) If the requested volume for EE changed but Spouse & Child did not, do not send the change record. 
											The same is for Spouse requested volume changed but EE & Child did not and Child requested volume changed but EE & Spouse did not.
											2) If all requested volume for EE, Spouse, & Child are null, do not send the record.
											I'll implement the code change and pull test file from production to test.
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 65
	SET 	@intJobsID 			= 556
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
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
					@intJobsID,
					@intLogLoadID,
					@varLSPrefix,
					@intNextYearMode,
					@intCampusEmployersID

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

exec sp_DATAOUT_Mary_Kay_C01_EOI	@intEmployersID, 
					@intJobsID,
					@intLogLoadID

--Call the Dynamic Mapper sp
/*
EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intLogLoadID, 
				1
*/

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
BUSINESS RULE
*************************************************************************/


-- UPDATE THE TERMINATION RECORDS 
IF @intTrackChanges = 1 
	BEGIN
		--Flag the New Records with a N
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
	
		/*
		--		Set Coverage End Date for termed records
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

		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutxxx', 'xxxxDate',	101


		-- Do not send term
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 11

				GOTO ERRORHANDLER
			END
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
		record is created for the other Life plan, then send a new record with for the new pending life plan information. 
		But do not include the other unchanged pending information because that information has already been sent on a previous file.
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
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOIHistory AS ADOH	ON	ADOH.[mapFileloadLogID]					=	@imapFileloadLogID_Last
																	AND	ADOH.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADOH.[MapperID]							=	DO.[MapperID]
																	AND	ISNULL(ADOH.[EEVolLifeReqVolume], '')	=	ISNULL(DO.[EEVolLifeReqVolume], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[EEVolLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[SPLifeCurrentVolume]	= 	NULL,
		[SPLifeReqVolume]		=	NULL,
		[SPLifeAmtUnderwrite]	=	NULL
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOIHistory AS ADOH	ON	ADOH.[mapFileloadLogID]					=	@imapFileloadLogID_Last
																	AND	ADOH.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADOH.[MapperID]							=	DO.[MapperID]
																	AND	ISNULL(ADOH.[SPLifeReqVolume], '')		=	ISNULL(DO.[SPLifeReqVolume], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SPLifeReqVolume] IS NOT NULL


UPDATE	DO
SET		[CHLifeCurrentVolume]	= 	NULL,
		[CHLifeReqVolume]		=	NULL,
		[CHLifeAmtUnderwrite]	=	NULL
FROM	DataOutMaryKayC01UnumEOI AS DO
		INNER JOIN ArchiveDataOutMaryKayC01UnumEOIHistory AS ADOH	ON	ADOH.[mapFileloadLogID]					=	@imapFileloadLogID_Last
																	AND	ADOH.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADOH.[MapperID]							=	DO.[MapperID]
																	AND	ISNULL(ADOH.[CHLifeReqVolume], '')		=	ISNULL(DO.[CHLifeReqVolume], '')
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


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
