CREATE PROCEDURE stage.sp_TrackChanges_BlueOval_C03_UHC
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)
								
AS

/******************************************************************
Purpose :   This Proc will Determine Changes for BAFF Coverage Records


Inputs  :   EmployersID
			JobID
			intTestMode
			intLogLoadID
		
Returns :   None

Authors	:	Christopher Richards		6/19/2002

History:	Thuy Bui					09/12/2003		Modified
														Version 1.18
														Added more columns for Coverage Type 2 & 
														Coverage Type 3 information
			Thuy Bui					04/27/2004		Modified
														Turn on track changes code
Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int
/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intTestMode	int
	DECLARE	@intLogLoadID	int
	
	SET 	@intEmployersID = 58
	SET 	@intJobsID 		= 23
	SET		@intTestMode 	= 1
	SET		@intLogLoadID 	= -1
*/

SET NOCOUNT ON



/**************************************	
--Get the Defaults - BASE Tran Count
**************************************/
SET	@intBaseTranCount = @@TRANCOUNT


/***********************
DETECT CHANGES
T	Record in the ArchiveDataOutBAFFEmployeeCoverage
	These are records that we have already sent through the Job
***********************/
/*
Mark records that changed and Termd
									@vcAdditionalClause	= ' 
															AND A.[mapEmployersID] 				= 	B.[mapEmployersID]
															AND ISNULL(A.[CoverageType], '''') 	= 	ISNULL(B.[CoverageType], '''')
															AND ISNULL(A.[CoverageType2], '''') = 	ISNULL(B.[CoverageType2], '''')
															AND ISNULL(A.[CoverageType3], '''') = 	ISNULL(B.[CoverageType3], '''')
															',
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= ' 
															AND A.[mapEmployersID] 				= 	B.[mapEmployersID]
															AND ISNULL(A.[CoverageType], '''') 	= 	ISNULL(B.[CoverageType], '''')
															AND ISNULL(A.[CoverageType2], '''') = 	ISNULL(B.[CoverageType2], '''')
															AND ISNULL(A.[CoverageType3], '''') = 	ISNULL(B.[CoverageType3], '''')
															',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


/**********************************************************************************************	
--				Update the CoverageEndDate
**********************************************************************************************/
DECLARE	@varValue	varchar(255)
SET		@varValue = CAST(GETDATE() as varchar)


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBlueOvalUHCC03Detail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112,
									@TermOnly				=	0


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBlueOvalUHCC03Detail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112,
									@TermOnly				=	0


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBlueOvalUHCC03Detail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate2',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112,
									@TermOnly				=	0


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBlueOvalUHCC03Detail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate2',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112,
									@TermOnly				=	0


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBlueOvalUHCC03Detail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate3',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112,
									@TermOnly				=	0


EXEC 	sp_TC_StampTermDate			@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBlueOvalUHCC03Detail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate3',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '40',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112,
									@TermOnly				=	0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

	
/**********************************************************************************************	
		Remove ErrorFlag of 99 if not all 3 CoverageEndDate fields are populated
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = Null
FROM	DataOutBlueOvalUHCC03Detail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] = 99
AND		[ActionFlag] = 'N'
AND		(
			[CoverageEndDate] IS NULL 	OR 
			[CoverageEndDate2] IS NULL	OR
			[CoverageEndDate3] IS NULL
		)
		

/**********************************************************************************************	
		Set ErrorFlag = 99 if all 3 CoverageEndDate fields are populated
**********************************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 99
FROM	DataOutBlueOvalUHCC03Detail AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ErrorFlag] IS NULL
AND		[ActionFlag] = 'N'
AND		(
			[CoverageEndDate] 	IS NOT NULL AND
			[CoverageEndDate2] 	IS NOT NULL AND
			[CoverageEndDate3] 	IS NOT NULL
		)
		

/**********************************************************************************************	
		Error The Records that did not get converted to the CoverageEndDate
**********************************************************************************************/
/*
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutBlueOvalUHCC03Detail DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.CoverageEndDate IS NULL
AND		DO.ActionFlag = 'T'

--Insert the Errors into the Error Table
DECLARE CsrError CURSOR FOR
SELECT 	RecordID
FROM	DataOutBlueOvalUHCC03Detail
WHERE   mapJobsID = @intJobsID
AND		CoverageEndDate IS NULL
AND		ActionFlag = 'T'

SET NOCOUNT ON

OPEN CsrError

FETCH NEXT FROM CsrError INTO @intRecordID

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN

		exec sp_map_InsertError		@intJobsID,
									'sp_ec_BlueOval_C03_NoCovRec',
									@intRecordID,
									'CoverageEndDate',
									'DataOutBlueOvalUHCC03Detail'
    END

    FETCH NEXT FROM CsrError INTO @intRecordID
END

CLOSE CsrError

DEALLOCATE CsrError

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
*/


/**********************************************************************************************	
--		Error the records that we have already sent as Termd
**********************************************************************************************/
-- Blank out Medical & RX fields if we already sent as term once
-- Terminated records will be included for 30 days since Run Date
UPDATE	DO
SET		[CoverageType] 					= Null,
		[CoverageStartDate] 			= Null,
		[CoverageChangeDate]			= Null,
		[CoverageEndDate]				= Null,
		[StructureField1] 				= Null,									--[StructureField1],]
		[StructureField2]				= Null,									--[StructureField2],
		[StructureField3]				= Null,									--[StructureField3],
		[StructureField4]				= Null,									--[StructureField4],
		[StructureField5]				= Null,									--[StructureField5],
		[MembersCovered]				= Null,									--[MembersCovered],
		-- [COBRAIndicatorCancelReason]	= Null,									--[COBRAIndicatorCancelReason],
		[CoverageType2] 				= Null,
		[CoverageStartDate2] 			= Null,
		[CoverageChangeDate2]			= Null,
		[CoverageEndDate2]				= Null,
		[StructureField12] 				= Null,									--[StructureField1],
		[StructureField22]				= Null,									--[StructureField2],
		[StructureField32]				= Null,									--[StructureField3],
		[StructureField42]				= Null,									--[StructureField4],
		-- [StructureField52]			= 'VE',									--[StructureField5],
		[MembersCovered2]				= Null									--[MembersCovered],
FROM	DataOutBlueOvalUHCC03Detail DO
		-- INNER JOIN ArchiveDataOutBlueOvalUHCC03Detail ADO ON ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DATEDIFF(d, CAST(DO.[CoverageEndDate] as datetime), GETDATE()) > 30 
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END


-- Blank out Medical & RX fields if we already sent as term once
UPDATE	DO
SET		[CoverageType3] 				= Null,
		[CoverageStartDate3] 			= Null,
		[CoverageChangeDate3]			= Null,
		[CoverageEndDate3]				= Null,
		[StructureField13] 				= Null,									--[StructureField1],
		[StructureField23]				= Null,									--[StructureField2],
		[StructureField33]				= Null,									--[StructureField3],
		[StructureField43]				= Null,									--[StructureField4],
		[StructureField53]				= Null,									--[StructureField5],
		[MembersCovered3]				= Null									--[MembersCovered],
FROM	DataOutBlueOvalUHCC03Detail DO
		-- INNER JOIN ArchiveDataOutBlueOvalUHCC03Detail ADO ON ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DATEDIFF(d, CAST(DO.[CoverageEndDate3] as datetime), GETDATE()) > 30 
		
IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END


-- Err out the record if all coverages term
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutBlueOvalUHCC03Detail AS DO
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ErrorFlag IS NULL
AND		(
			DO.[CoverageType] IS NULL AND
			DO.[CoverageType2] IS NULL AND
			DO.[CoverageType3] IS NULL
		)


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1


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
			WHEN 1 THEN 'Error There was a General Error in the SP'
			WHEN 2 THEN 'Error There was a Problem Inserting the Archive Record into the DataOut Table'
			WHEN 3 THEN 'Error There was a Problem Inserting the record into the History Table'
			WHEN 4 THEN 'Error There was a Problem deleting the current Archive Table'
			WHEN 5 THEN 'Error There was a Problem Inserting the current records into the Archive Table'
			WHEN 6 THEN 'Error There was a Problem Updating the 1 - Current CoverageBeginDate for Records'
			WHEN 7 THEN 'Error There was a Problem Performing the Error Logging'
			WHEN 8 THEN 'Error Erroring out records that have already Termd, Medical.'
			WHEN 9 THEN 'Error Erroring out records that have already Termd, Dental.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
