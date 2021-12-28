CREATE PROCEDURE stage.sp_TrackChanges_Northside_P01P02_Payroll_2007
	(	
		@intEmployersID		as int,
		@intJobsID 			as int,
		@intTestMode 		as int,
		@intFileLoadLogID	as int,
		@intFirstFeed		as int,
		@intSecondFeed		as int
	)

AS

/******************************************************************
Purpose :	This Proc will Track the Changes between the BiWeekly Health Plans Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			11/11/2002

History:	Hung Bui			11/11/2002		Created

			Thuy Bui			08/13/2003		Modified
												o	The file should not contain any termination, additions or changes 
													where the effective date is later than the end of the month in which 
													the file is sent to Northside. 
												o	Example:  If an employee is terminated in May with extended benefits 
													through August, the employees terminated deduction records will not 
													be sent until August. 
												o	If the employee makes changes to a deduction and then terminates the 
													benefit within the same month, the file will contain a change record 
													and 2 terminated deduction records for that benefit. 
												o	Example: If an employee changes coverage levels on their medical plan 
													effective 5/12/2003 and then terminates employment where their 
													coverage ends 5/31/2003, the file will contain the following records:
													112 D 5/11/03
													111 C 5/12/03
													111 D 5/31/03

			Chris Richards		Modified		1/6/2003
												Added code to look at the Term's from 2002
												to make sure not to send those people.

			Thuy Bui			Modified		01/09/2004
												Do not send FSA

			Thuy Bui			Modified		01/22/2004
												Do not send term for changes other than DEDC_CODE change
			
			Thuy Bui			08/18/2004		Added code for version 2004.8
												If Deduction Code is being termed, Set to Coverage End Date
												Else set to the greater of (Coverage Begin Date, Coverage Change Date, Coverage Cost Change Date and 1/1/2003)
			Thuy Bui			9/15/2004		Use current mapFileLoadLogID instead of the old one
			Thuy Bui			10/20/2004		There is a  problem of how P01 P02 send D record for deduction code 016, 
												sequence 1.
												If the employee changes product 14 to opt-out.that record need to be added
												back
			Thuy Bui			12/06/2004		Added mapJobsID to the join clause
			
			Richard W Collins	08/22/2005		Per TD #4604 if the post tax record for Product 14 changes send the pretax record as well
			
			Richard W Collins	10/05/2005		Fixed bug by replacing specific job # with @intJobsID
			
			Thuy Bui			12/04/2006		Andrew Perkins <aperkins>, 12/1/2006: Thuy/Richard:
												Per client, the DEDC Codes 18, 78, 338, 340, and 904 should not EVER have 
												a DEDC-CAFE flag indicator of 'Y'. Please update logic to ensure that file
												follows this logic. Thanks!
												
			Richard W Collins	01/05/2007		TD #1763 - Added 857 to the list of DEDC_CAFE Flags to set to N
			
			Richard W Collins	02/07/2007		TD #2126
												Prod 1, Opt 15 is Dedcution codes are being brought into the file even though
												there is no change to the coverage.
												
			Richard W Collins	02/08/2007		TD #2126
												Fixed bug in logic looking at ADO.ActionFlag
												
			Richard W Collins	02/28/2007		TD #2126
												Fixed bug in logic looking at DO.ActionFlag	
												
			Richard W Collins	05/03/2007		TD #2297
												Added day to Error Code 99 date comparison logic for cutoff on sending records future effective.

Notes:		

Sample:

exec 	sp_TrackChanges_Northside_P01P02_Payroll_2007 24, 262, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varDeleteArchiveTable			varchar(255)
DECLARE	@varRemoveDuplicate				varchar(255)
DECLARE @intRemoveDuplicate				int
DECLARE	@intDeleteArchiveTable			int
DECLARE	@varLastDayOfTheMonth			varchar(255)
DECLARE	@intLastDayOfTheMonth			int
DECLARE	@varValueInPlaceOfLastDayOfTheMonth			varchar(255)
DECLARE	@dteValueInPlaceOfLastDayOfTheMonth	datetime
DECLARE	@varDoNotSendFSA		varchar(255)
DECLARE	@iDoNotSendFSA			int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intTestMode 		int
	DECLARE @intFileLoadLogID	int
	DECLARE	@intFirstFeed		int
	DECLARE	@intSecondFeed		int
	
	SET 	@intEmployersID 	= 24
	SET 	@intJobsID 			= xxx
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID	= -1
	SET		@intFirstFeed		= 1
	SET 	@intSecondFeed		= 0
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DeleteArchiveTable', 	@varDeleteArchiveTable OUTPUT

IF	@varDeleteArchiveTable IS NULL OR @varDeleteArchiveTable = '0'
	SET	@intDeleteArchiveTable = 0
ELSE
	SET	@intDeleteArchiveTable = 1
	

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'LastDayOfTheMonth', 	@varLastDayOfTheMonth OUTPUT

IF	@varLastDayOfTheMonth IS NULL OR @varLastDayOfTheMonth = '0'
	SET	@intLastDayOfTheMonth = 0
ELSE
	SET	@intLastDayOfTheMonth = 1
	

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ValueInPlaceOfLastDayOfTheMonth', 	@varValueInPlaceOfLastDayOfTheMonth OUTPUT

IF	@varValueInPlaceOfLastDayOfTheMonth IS NULL
	SET	@dteValueInPlaceOfLastDayOfTheMonth = GETDATE()
ELSE
	SET	@dteValueInPlaceOfLastDayOfTheMonth = CAST(@varValueInPlaceOfLastDayOfTheMonth AS datetime)
	

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DoNotSendFSA',			@varDoNotSendFSA 			OUTPUT

IF ISNULL(@varDoNotSendFSA, '0') = '0'
	SET @iDoNotSendFSA = 0
ELSE
	SET @iDoNotSendFSA = 1

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'NISDPayroll_ErrorDuplicateProduct_1_Opt_15',	@varRemoveDuplicate 			OUTPUT

IF ISNULL(@varRemoveDuplicate, '0') = '0'
	SET @intRemoveDuplicate = 0
ELSE
	SET @intRemoveDuplicate = 1


/*********************************************
If we are on the First or Second Feed, Delete the Archive
*********************************************/
IF	@intTestMode = 0
	BEGIN
		IF	@intFirstFeed = 1 AND @intDeleteArchiveTable = 1
			BEGIN
				DELETE
				FROM	ArchiveDataOutNorthsideP01P02MedicalPayroll
				WHERE	mapJobsID = @intJobsID
			END

		IF	@intSecondFeed = 1 AND @intDeleteArchiveTable = 1
			BEGIN
				DELETE
				FROM	ArchiveDataOutNorthsideP01P02MedicalPayroll
				WHERE	mapJobsID = @intJobsID
			END
	END


/**********************************************
Error Termd Records that weren't sent
***********************************************/
UPDATE	DO
SET		ErrorFlag = 4
FROM 	DataOutNorthsideP01P02MedicalPayroll DO
		LEFT JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[ActionFlag] IS 	NULL
AND		DO.[DED_REC_ID] = 	'D'
AND		ADO.[MapperID] 	IS 	NULL


/*********************************************
Ident New Records
*********************************************/
UPDATE	DO
SET		ActionFlag = 'N'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		LEFT JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE	DO.mapJobsID = @intJobsID
AND		ADO.MapperID IS NULL


/*********************************************
Flag the Changed Records with a 'C' or 'O'
*********************************************/
--			C = Cost Change
UPDATE	DO
SET		[ActionFlag] = 'C'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE	DO.mapJobsID = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		(
			CAST(ISNULL(DO.[DEDC_AMT], 0) AS float)		!= 	CAST(ISNULL(ADO.[DEDC_AMT], 0) AS float)
		OR 	DO.[EFFECTIVE_DATE] 						!= 	ADO.[EFFECTIVE_DATE]
		-- OR 	ISNULL(DO.[CoverageChangeDate], '') 	!= 	ISNULL(ADO.[CoverageChangeDate], '')
		OR	ISNULL(DO.[DEDC_CAFE], '') 					!= 	ISNULL(ADO.[DEDC_CAFE], '')
		)


--			O = Cost Change
UPDATE	DO
SET		[ActionFlag] = 'O'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE	DO.mapJobsID = @intJobsID
AND		(
			ISNULL(DO.[DEDC_CODE], '') != ISNULL(ADO.[DEDC_CODE], '')
		)


-- Set [EFFECTIVE_DATE] to [CoverageChangeDate] if [EFFECTIVE_DATE] != [CoverageChangeDate]
/*
UPDATE	DO
SET		[EFFECTIVE_DATE] = [CoverageChangeDate]
FROM	DataOutNorthsideP01P02MedicalPayroll DO
WHERE	DO.mapJobsID = @intJobsID
AND		[ActionFlag] = 'C'
AND		ISNULL([EFFECTIVE_DATE], '') != ISNULL([CoverageChangeDate], '')
*/


/*********************************************
		Add termed records to this pull
*********************************************/
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll

SELECT	DISTINCT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		 DO.[mapFileLoadLogID],
		--[RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		'D',
		ADO.[DEDC_STAFF_ID],
		ADO.[DEDC_FREQ],
		ADO.[DEDC_CODE],
		ADO.[DEDC_SEQ],
		ADO.[DEDC_AMT],
		ADO.[DEDC_REM],
		ADO.[DEDC_CAFE],
		ADO.[DEDC_CASE],
		ADO.[DEDC_CAUSE],
		ADO.[DEDC_VENDOR],
		DATEADD(dd, -1, DO.[EFFECTIVE_DATE]),
		ADO.[FILLER_13],
		ADO.[ProductsID],
		ADO.[ProductEmployerKey],
		ADO.[OptionsID],
		ADO.[OptionEmployerKey],
		ADO.[Volume],
		ADO.[CoverageLevelID],
		ADO.[CoverageBeginDate],
		ADO.[CoverageChangeDate],
		ADO.[CoverageEndDate],
		ADO.[OrgField4EmployerKey],
		ADO.[CoverageCostChangeDate],
		Null,
		'TO'
FROM 	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE 	DO.mapJobsID = @intJobsID
AND		(
			(
				DO.[ErrorFlag] IS NOT NULL
			AND	ADO.[ErrorFlag] IS NULL
			)
		OR
			(
				DO.[ActionFlag] = 'O'
			)
		)


/*********************************************
		Add product 14 termed records to this pull
		when changed to opt out (option 8)
*********************************************/
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll

SELECT	DISTINCT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		 DO.[mapFileLoadLogID],
		--[RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		'D',
		ADO.[DEDC_STAFF_ID],
		ADO.[DEDC_FREQ],
		ADO.[DEDC_CODE],
		ADO.[DEDC_SEQ],
		ADO.[DEDC_AMT],
		ADO.[DEDC_REM],
		ADO.[DEDC_CAFE],
		ADO.[DEDC_CASE],
		ADO.[DEDC_CAUSE],
		ADO.[DEDC_VENDOR],
		DATEADD(dd, -1, DO.[EFFECTIVE_DATE]),
		ADO.[FILLER_13],
		ADO.[ProductsID],
		ADO.[ProductEmployerKey],
		ADO.[OptionsID],
		ADO.[OptionEmployerKey],
		ADO.[Volume],
		ADO.[CoverageLevelID],
		ADO.[CoverageBeginDate],
		ADO.[CoverageChangeDate],
		ADO.[CoverageEndDate],
		ADO.[OrgField4EmployerKey],
		ADO.[CoverageCostChangeDate],
		Null,
		'TO'
FROM 	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE 	DO.[mapJobsID] 			= 	@intJobsID
AND		DO.[ProductEmployerKey] = 	'14'
AND		DO.[OptionEmployerKey] 	= 	'8'


/*
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll

SELECT	DISTINCT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		 DO.[mapFileLoadLogID],
		--[RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		'D',
		ADO.[DEDC_STAFF_ID],
		ADO.[DEDC_FREQ],
		ADO.[DEDC_CODE],
		ADO.[DEDC_SEQ],
		ADO.[DEDC_AMT],
		ADO.[DEDC_REM],
		ADO.[DEDC_CAFE],
		ADO.[DEDC_CASE],
		ADO.[DEDC_CAUSE],
		ADO.[DEDC_VENDOR],
		--DATEADD(dd, -1, DO.[CoverageChangeDate]),
		[EFFECTIVE_DATE] = 
			CASE 
				WHEN DO.[CoverageEndDate] IS Null 
					THEN DO.[CoverageChangeDate]
				WHEN DO.[CoverageEndDate] IS NOT Null AND CAST(DO.[CoverageEndDate] AS datetime) >= CAST(DO.[CoverageChangeDate] AS datetime) 
					THEN DATEADD(dd, -1, DO.[CoverageEndDate])
				ELSE DATEADD(dd, -1, DO.[EFFECTIVE_DATE])
			END,
		ADO.[FILLER_13],
		ADO.[ProductsID],
		ADO.[ProductEmployerKey],
		ADO.[OptionsID],
		ADO.[OptionEmployerKey],
		ADO.[Volume],
		ADO.[CoverageLevelID],
		ADO.[CoverageBeginDate],
		ADO.[CoverageChangeDate],
		ADO.[CoverageEndDate],
		ADO.[OrgField4EmployerKey],
		Null,
		'TC'
FROM 	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	
			ON 	DO.MapperID = ADO.MapperID
			AND DO.ProductEmployerKey = ADO.ProductEmployerKey
			AND	ISNULL(DO.DEDC_SEQ,'') = ISNULL(ADO.DEDC_SEQ,'')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'C'
*/


/*********************************************
	For deduction code 901,902,903,904

	If the deduction code has changed, 
	then add back the termination of the change record 
	If the deduction code has not changed, 
	then do not add back the termination of the change record.
*********************************************/
/*
UPDATE	DOT
SET		[ErrorFlag] = 6
FROM 	DataOutNorthsideP01P02MedicalPayroll DOC
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DOT
			ON 	DOT.[MapperID] 				= DOC.[MapperID]
			AND DOT.[ProductEmployerKey] 	= DOC.[ProductEmployerKey]
			AND	ISNULL(DOT.[DEDC_SEQ], '') 	= ISNULL(DOC.[DEDC_SEQ], '')
			AND	ISNULL(DOT.[DEDC_CODE], '')	= ISNULL(DOC.[DEDC_CODE], '')
WHERE 	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ActionFlag] = 'TC'
AND		DOT.[ErrorFlag] IS Null
AND		DOT.[DEDC_CODE] IN ('901', '902', '903', '904')
AND		DOC.[ActionFlag] = 'C'
*/


/*********************************************
	Add back record from the future table if 
	it is now allright to send
*********************************************/
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll

SELECT	DISTINCT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		 DO.[mapFileLoadLogID],
		--[RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		ADO.[DED_REC_ID],
		ADO.[DEDC_STAFF_ID],
		ADO.[DEDC_FREQ],
		ADO.[DEDC_CODE],
		ADO.[DEDC_SEQ],
		ADO.[DEDC_AMT],
		ADO.[DEDC_REM],
		ADO.[DEDC_CAFE],
		ADO.[DEDC_CASE],
		ADO.[DEDC_CAUSE],
		ADO.[DEDC_VENDOR],
		ADO.[EFFECTIVE_DATE],
		ADO.[FILLER_13],
		ADO.[ProductsID],
		ADO.[ProductEmployerKey],
		ADO.[OptionsID],
		ADO.[OptionEmployerKey],
		ADO.[Volume],
		ADO.[CoverageLevelID],
		ADO.[CoverageBeginDate],
		ADO.[CoverageChangeDate],
		ADO.[CoverageEndDate],
		ADO.[OrgField4EmployerKey],
		ADO.[CoverageCostChangeDate],
		Null,
		'F'
FROM 	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayrollFuture ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																			AND	ADO.[MapperID] 				= 	DO.[MapperID]
																			AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																			AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ],'')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
-- TNB 20040204 CODECHANGE
-- We only want to add a record from the future table
-- if a change record is not already exist
AND		DO.[ActionFlag] IS NULL


/*********************************************
	If the employee makes changes to a deduction and then terminates the 
	benefit within the same month, the file will contain a change record 
	and 2 terminated deduction records for that benefit. 

	Example: If an employee changes coverage levels on their medical plan 
	effective 5/12/2003 and then terminates employment where their 
	coverage ends 5/31/2003, the file will contain the following records:
	112 D 5/11/03
	111 C 5/12/03
	111 D 5/31/03
*********************************************/
--		SM = Deduction Change and terminates the benefit w/in the same month
UPDATE	DO
SET		[DED_REC_ID] = 'C',
		[EFFECTIVE_DATE] = DO.[CoverageChangeDate],
		[ActionFlag] = 'SM'
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																	AND	ADO.[MapperID] 				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE	DO.[mapJobsID] = @intJobsID
--AND		DO.[ErrorFlag] IS NULL
AND		(
			DO.[DEDC_CODE] != ADO.[DEDC_CODE]
		)
AND		MONTH(CAST(DO.[EFFECTIVE_DATE] AS datetime)) = MONTH(CAST(DO.[CoverageEndDate] AS datetime))


-- Term record with EFFECTIVE_DATE = CoverageEndDate
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll

SELECT	DISTINCT
		DO.[mapEmployersID],
		DO.[mapJobsID],
		DO.[mapFileLoadLogID],
		--[RecordID],
		DO.[PersonsID],
		DO.[PersonsMapperID],
		DO.[DependentsMapperID],
		DO.[MapperID],
		'D',
		DO.[DEDC_STAFF_ID],
		DO.[DEDC_FREQ],
		DO.[DEDC_CODE],
		DO.[DEDC_SEQ],
		DO.[DEDC_AMT],
		DO.[DEDC_REM],
		DO.[DEDC_CAFE],
		DO.[DEDC_CASE],
		DO.[DEDC_CAUSE],
		DO.[DEDC_VENDOR],
		DO.[CoverageEndDate],
		DO.[FILLER_13],
		DO.[ProductsID],
		DO.[ProductEmployerKey],
		DO.[OptionsID],
		DO.[OptionEmployerKey],
		DO.[Volume],
		DO.[CoverageLevelID],
		DO.[CoverageBeginDate],
		DO.[CoverageChangeDate],
		DO.[CoverageEndDate],
		DO.[OrgField4EmployerKey],
		DO.[CoverageCostChangeDate],
		Null,
		'TSM1'
FROM 	DataOutNorthsideP01P02MedicalPayroll AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'SM'


-- Term record with EFFECTIVE_DATE = Current SM record CoverageChangeDate - 1
INSERT	INTO DataOutNorthsideP01P02MedicalPayroll

SELECT	DISTINCT
		ADO.[mapEmployersID],
		ADO.[mapJobsID],
		 DO.[mapFileLoadLogID],
		--[RecordID],
		ADO.[PersonsID],
		ADO.[PersonsMapperID],
		ADO.[DependentsMapperID],
		ADO.[MapperID],
		'D',
		ADO.[DEDC_STAFF_ID],
		ADO.[DEDC_FREQ],
		ADO.[DEDC_CODE],
		ADO.[DEDC_SEQ],
		ADO.[DEDC_AMT],
		ADO.[DEDC_REM],
		ADO.[DEDC_CAFE],
		ADO.[DEDC_CASE],
		ADO.[DEDC_CAUSE],
		ADO.[DEDC_VENDOR],
		DATEADD(dd, -1, DO.[EFFECTIVE_DATE]),
		ADO.[FILLER_13],
		ADO.[ProductsID],
		ADO.[ProductEmployerKey],
		ADO.[OptionsID],
		ADO.[OptionEmployerKey],
		ADO.[Volume],
		ADO.[CoverageLevelID],
		ADO.[CoverageBeginDate],
		ADO.[CoverageChangeDate],
		ADO.[CoverageEndDate],
		ADO.[OrgField4EmployerKey],
		ADO.[CoverageCostChangeDate],
		Null,
		'TSM2'
FROM 	DataOutNorthsideP01P02MedicalPayroll AS DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO 	ON 	ADO.[mapJobsID]				= 	DO.[mapJobsID]
																	AND	ADO.[MapperID]				= 	DO.[MapperID]
																	AND ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																	AND	ISNULL(ADO.[DEDC_SEQ], '') 	= ISNULL(ADO.[DEDC_SEQ], '')
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'SM'


-- If there are 2 termination records, one for regular termination
-- and one is for Same Month Termination, then err out the regular
-- termination record
UPDATE	DOT
SET		[ErrorFlag] = 5
FROM 	DataOutNorthsideP01P02MedicalPayroll AS DOT
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll DOSMT		ON 	DOSMT.[mapJobsID]	= 	DOT.[mapJobsID]
																	AND DOSMT.[MapperID] 	= 	DOT.[MapperID]
																	AND DOSMT.[DEDC_CODE] 	= 	DOT.[DEDC_CODE]
																	AND	DOSMT.[ErrorFlag] 	IS 	NULL
																	AND	DOSMT.[ActionFlag] 	IN 	('TSM1', 'TSM2')
WHERE 	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ErrorFlag] IS NULL
AND		DOT.[ActionFlag] IN ('TC', 'TO')


/*********************************************
	The file should not contain any termination, 
	additions or changes where the effective date 
	is later than the end of the month in which 
	the file is sent to Northside.
	-- TD #2297 - Use day after 1st of month to
	-- determine whether or not to error out record
*********************************************/
DECLARE @dtToday 			AS datetime
DECLARE @dtLastDayOfMonth 	AS datetime

SET @dtToday = GETDATE()

IF @intLastDayOfTheMonth = 1
	-- TD 2297
	SET @dtLastDayOfMonth = DateAdd(d,1,[dbo].[mapGetLastDayOfCurrentMonth](@dtToday))
ELSE
	SET @dtLastDayOfMonth = @dteValueInPlaceOfLastDayOfTheMonth

UPDATE	DO
SET		[ErrorFlag] = '99'
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[EFFECTIVE_DATE] IS NOT NULL
AND		CAST(DO.[EFFECTIVE_DATE] AS datetime) > @dtLastDayOfMonth
													

/******************************************
Error the Products that we aren't Sending
******************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		[ErrorFlag] = 7
WHERE	[mapJobsID] = @intJobsID
--	AND		ProductEmployerKey IN ('13','24','26','29','56')
AND		[ProductEmployerKey] IN ('13','26','29','56', '75')
AND		[ErrorFlag] IS NULL


/******************************************
Error the Products that were Opt Out
******************************************/
UPDATE	DataOutNorthsideP01P02MedicalPayroll
SET		[ErrorFlag] = 8
WHERE	[mapJobsID] = @intJobsID
AND		(
			(
				[ProductEmployerKey] 	= '2' AND
				[OptionEmployerKey] 	= '5'
			) OR
			(
				[ProductEmployerKey] 	= '3' AND
				[OptionEmployerKey] 	= '2'
			) OR
			(
				[ProductEmployerKey] 	= '14' AND
				[OptionEmployerKey] 	= '8'
			) OR
			(
				[ProductEmployerKey] 	= '19' AND
				[OptionEmployerKey] 	= '2'
			) OR
			(
				[ProductEmployerKey] 	= '20' AND
				[OptionEmployerKey] 	= '2'
			) OR
			(
				[ProductEmployerKey] 	= '30' AND
				[OptionEmployerKey] 	= '2'
			) OR
			(
				[ProductEmployerKey] 	= '43' AND
				[OptionEmployerKey] 	= '4'
			) OR
			(
				[ProductEmployerKey] 	= '55' AND
				[OptionEmployerKey] 	= '99'
			)
		)
AND		[ErrorFlag] IS NULL


/******************************************
		Per Nuchada on 01/05/2004
		Err the record if it has the coverage end date
		in the Archive and in this pull
******************************************/
UPDATE	DO
SET		[ErrorFlag] = 10
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll AS ADO	ON	ADO.[mapJobsID] 			= 	DO.[mapJobsID]
																		AND	ADO.[MapperID]				= 	DO.[MapperID]
																		AND	ADO.[ProductEmployerKey] 	= 	DO.[ProductEmployerKey]
																		AND	ISNULL(ADO.[DEDC_SEQ], '') 	= 	ISNULL(DO.[DEDC_SEQ], '')
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[CoverageEndDate] IS NOT NULL
AND 	ADO.[CoverageEndDate] IS NOT NULL


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNorthsideP01P02MedicalPayroll', 'EFFECTIVE_DATE', 112


/*********************************************
Delete the records that were terms already - CCR 1/6/2003
**********************************************/
DELETE	DO
FROM	DataOutNorthsideP01P02MedicalPayroll DO
		INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll_Term DOT
			ON 	DO.[mapJobsID] 							= 	DOT.[mapJobsID]
			AND DO.[MapperID] 							= 	DOT.[MapperID]
			AND DO.[DED_REC_ID] 						= 	DOT.[DED_REC_ID]
			AND ISNULL(DO.[DEDC_CODE], '') 				= 	ISNULL(DOT.[DEDC_CODE], '')
--			AND DO.[EFFECTIVE_DATE] 					= 	DOT.[EFFECTIVE_DATE] 					---I think EffectiveDates are different between PlanYears
			AND ISNULL(DO.[ProductEmployerKey], '') 	= 	ISNULL(DOT.[ProductEmployerKey], '')
			AND ISNULL(DO.[OptionEmployerKey], '') 		= 	ISNULL(DOT.[OptionEmployerKey], '')
			AND ISNULL(DO.[CoverageChangeDate], '') 	= 	ISNULL(DOT.[CoverageChangeDate], '')
			AND ISNULL(DO.[CoverageEndDate], '') 		= 	ISNULL(DOT.[CoverageEndDate], '')
WHERE	DO.[mapJobsID] = @intJobsID


/*****************************
		iDoNotSendFSA
*****************************/
IF @iDoNotSendFSA = 1
	BEGIN
		UPDATE	DO
		SET		[ErrorFlag] = 12
		FROM	DataOutNorthsideP01P02MedicalPayroll DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[ProductEmployerKey] IN ('19', '20')
		AND		[ErrorFlag] IS NULL
	END


/*****************************
	Richard W Collins
	Per TD #4604 if the post tax record for Product 14 changes send the pretax record as well
*****************************/
UPDATE	D2
SET		D2.[ActionFlag] = 'C'
FROM	DataOutNorthsideP01P02MedicalPayroll D1
		INNER JOIN 	DataOutNorthsideP01P02MedicalPayroll D2
		ON 		D1.[mapJobsID] 			=	D2.[mapJobsID]
		AND		D1.[PersonsID]			=	D2.[PersonsID]
		AND		D1.[ProductEmployerKey] = 	D2.[ProductEmployerKey]
		AND		ISNULL(D1.DeDC_SEQ,'')	= 	'1'		-- PostTax
		AND		ISNULL(D2.DeDC_SEQ,'')	=	''		-- PreTax
		AND		D1.[ActionFlag] IS NOT NULL
		AND		D2.[ActionFlag]	IS NULL
		AND		D1.[ErrorFlag] 	IS NULL
		AND		D2.[ErrorFlag]	IS NULL
where 	D1.[mapJobsID] 				= @intJobsID
and 	D1.[ProductEmployerKey] 	= '14'


/*****************************
		TNB
		Per TD #1762, Andrew Perkins, Do not send record w/ DEDC_CAFE = 'Y'
*****************************/
/*
UPDATE	DO14
SET		[ErrorFlag] = 13
FROM 	DataOutNorthsideP01P02MedicalPayroll AS DO14
		INNER JOIN DataOutNorthsideP01P02MedicalPayroll AS DO1	ON	DO1.[mapJobsID]	=	DO14.[mapJobsID]
																AND	DO1.[MapperID]	=	DO14.[MapperID]
																AND	DO1.[ProductEmployerKey] = '1'
																AND	DO1.[OptionEmployerKey] = '15'
WHERE 	DO14.[mapJobsID] = @intJobsID
AND 	DO14.[ErrorFlag] IS NULL 
AND		DO14.[ProductEmployerKey] = '14'
AND		DO14.[DEDC_CAFE] = 'Y'
*/


/*****************************
		TD #1761
		Andrew Perkins <aperkins>, 12/1/2006: Thuy/Richard:
		Per client, the DEDC Codes 18, 78, 338, 340, and 904 should not EVER have a DEDC-CAFE flag indicator of 'Y'. 
		Please update logic to ensure that file follows this logic. Thanks!
		
		--UPDATED TD #1763
		Also add Deduction code 857, 337, 339 to the list of DEDC_CAFE Flags to set to N
*****************************/
UPDATE	DO
SET		[DEDC_CAFE] = 'N'
FROM	DataOutNorthsideP01P02MedicalPayroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		ISNULL([DEDC_CODE], '') IN ('018', '078', '337', '338', '339', '340', '857', '904')
AND		ISNULL([DEDC_CAFE], '') != 'N'


/*****************************
		TD #2126
		Prod 1, Opt 15 is Dedcution codes are being brought into the file even though there is no change 
		to the coverage.
		This causing NISD to verify every record and is causing some delay in getting payroll in on time.
*****************************/

IF(@intRemoveDuplicate = 1)
BEGIN

	UPDATE 	DO
	SET		ErrorFLag  = '17'
	FROM	DataOutNorthsideP01P02MedicalPayroll DO
			INNER JOIN ArchiveDataOutNorthsideP01P02MedicalPayroll ADO
				ON DO.[mapJobsID] = ADO.[mapJobsID]
				AND DO.[PersonsID] = ADO.[PersonsID]
				AND ISNULL(DO.[DEDC_CODE],'') = ISNULL(ADO.[DEDC_CODE],'') 
				AND CAST(ISNULL(DO.[DEDC_AMT],0) as decimal(18,2)) = CAST(ISNULL(ADO.[DEDC_AMT],0) as decimal(18,2))
				AND ISNULL(DO.[EFFECTIVE_DATE],'') = ISNULL(ADO.[EFFECTIVE_DATE],'') 
				AND DO.[ProductEmployerKey] = ADO.[ProductEmployerKey]
				AND DO.[OptionEmployerKey] = ADO.[OptionEmployerKey]
				AND DO.[ProductEmployerKey] = '1'
				AND DO.[OptionEmployerKey] = '15'
	WHERE	DO.[mapJobsID] = @intJobsID
	--TD #2126
	--AND 	ADO.[Errorflag] IS NULL
	--AND 	ADO.[ActionFlag] IS NOT NULL
	AND 	DO.[ErrorFlag] IS NULL
	AND 	DO.[ActionFlag] IS NOT NULL


END
/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC dbo.sp_br_ArchiveDataOut	@intEmployersID, 
								@intJobsID,
								@intTestMode,
								@intLogHistory = 1,
								@intLogErrorsToArchive = 1


IF @intTestMode = 0
	BEGIN
		/**********************************************************************************************	
		--		Start the Transaction
		**********************************************************************************************/
		BEGIN TRANSACTION 
			--Delete the Old Record from the Table
			DELETE	ADOF
			FROM	ArchiveDataOutNorthsideP01P02MedicalPayrollFuture ADOF
			WHERE	ADOF.[mapJobsID] = @intJobsID

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 6
					GOTO ERRORHANDLER
				END


			--Insert the Records into the ArchiveDataOutNorthsideP01P02MedicalPayrollFuture Table
			INSERT	INTO ArchiveDataOutNorthsideP01P02MedicalPayrollFuture
			SELECT	*
			FROM	DataOutNorthsideP01P02MedicalPayroll
			WHERE	[mapJobsID] = @intJobsID
			AND		[ErrorFlag] = '99'
			AND		[ActionFlag] IS NOT NULL

			IF @@ERROR != 0 
				BEGIN
					SET @intError = 7
					GOTO ERRORHANDLER
				END


		/**********************************************************************************************	
		--		Commit the Transaction
		**********************************************************************************************/
		COMMIT TRANSACTION
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			WHEN 3 THEN 'Error There was a Problem populating the ArchiveDataOutBelcanC05FSAMedicalMutualHistory Tables'
			WHEN 4 THEN 'Error There was a Problem deleting the ArchiveDataOutBelcanC05FSAMedicalMutual Tables'
			WHEN 5 THEN 'Error There was a Problem populating the ArchiveDataOutBelcanC05FSAMedicalMutual Tables'
			WHEN 6 THEN 'Error There was a Problem Deleting the ArchiveDataOutNorthsideP01P02MedicalPayrollFuture Table.'
			WHEN 7 THEN 'Error There was a Problem Inserting record into the ArchiveDataOutNorthsideP01P02MedicalPayrollFuture Table.'
			WHEN 8 THEN 'Error There was a Problem Error the Products that were Opt Out.'
			WHEN 10 THEN 'Error There was a Problem Error record that has the same coverage end date.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
