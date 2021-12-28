CREATE PROCEDURE [dbo].[sp_dp_Interface_PERA_P01]
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intLogLoadID		as int,
								@intTestMode		as int,
								@intAuditMode		as int,
								@intTrackChanges 	as int
								)
AS
/******************************************************************
Purpose :	This Proc will do a 
Inputs  :   EmployersID
			JobID
		
Returns :   None
Authors	:	Richard W Collins	03/28/2006
History:	Richard W Collins	03/28/2006
			Created to Test PERA Consolidation
Notes:		
Sample:
DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int
SET 	@intEmployersID	= 68
SET		@intJobsID 		= 632
exec 	dbo.sp_dp_Interface_PERA_P01 	@intEmployersID, 
									@intJobsID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 68
	SET 	@intJobsID 			= 632
*/
SET NOCOUNT ON
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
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
		Custom mapping
*************************************************************************/
DECLARE @varSPMapperData	varchar(255)
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePERA',  @varSPMapperData OUTPUT
SET	ANSI_WARNINGS OFF
create table #tmpAssg
	(
		PersonsID			int,
		AssignmentDate		smalldatetime
	)
create table #tmpBeg
	(
		PersonsID			int,
		CoverageBeginDate	smalldatetime
	)
create table #tmpEnd
	(
		PersonsID			int,
		CoverageEndDate		smalldatetime
	)
create table #tmpDeath
	(
		PersonsID			int,
		DeathDate			smalldatetime
	)
create table #tmpTerm
	(
		PersonsID			int,
		TerminationDate		smalldatetime
	)
create table #tmpChange
	(
		PersonsID			int,
		DataChangeDate		smalldatetime
	)
IF ISNULL(@varSPMapperData, '0') = '0'
	BEGIN
		INSERT	INTO #tmpAssg
		SELECT	P.[PersonsID],
				MAX(PC.[AssignmentDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
														AND	OPT.[OptOutFlag] 			= 	0
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[AssignmentDate]
		INSERT	INTO #tmpBeg
		SELECT	P.[PersonsID],
				MAX(PC.[CoverageBeginDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
														AND	OPT.[OptOutFlag] 			= 	0
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[CoverageBeginDate]
		INSERT	INTO #tmpEnd
		SELECT	P.[PersonsID],
				MAX(PC.[CoverageEndDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
														AND	OPT.[OptOutFlag] 			= 	0
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[CoverageEndDate]
		INSERT	INTO #tmpDeath
		SELECT	P.[PersonsID],
				P.[DeathDate]
		FROM	Persons50 AS P
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				P.[DeathDate]
		INSERT	INTO #tmpTerm
		SELECT	P.[PersonsID],
				P.[TerminationDate]
		FROM	Persons50 AS P
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				P.[TerminationDate]
		INSERT	INTO #tmpChange
		SELECT	P.[PersonsID],
				MAX(PC.[DataChangeDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
														AND	OPT.[OptOutFlag] 			= 	0
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[DataChangeDate]
		-- Default DateCode to CoverageBeginDate for Base pull
		UPDATE	DO
		SET		[DateCode]	=	2
		FROM	DataOutPERAP01 AS DO
		WHERE	[mapJobsID] = @intJobsID
	END
ELSE
	BEGIN
		INSERT	INTO #tmpAssg
		SELECT	P.[PersonsID],
				MAX(PC.[AssignmentDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[AssignmentDate]
		INSERT	INTO #tmpBeg
		SELECT	P.[PersonsID],
				MAX(PC.[CoverageBeginDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[CoverageBeginDate]
		INSERT	INTO #tmpEnd
		SELECT	P.[PersonsID],
				MAX(PC.[CoverageEndDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[CoverageEndDate]
		INSERT	INTO #tmpDeath
		SELECT	P.[PersonsID],
				P.[DeathDate]
		FROM	Persons50 AS P
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				P.[DeathDate]
		INSERT	INTO #tmpTerm
		SELECT	P.[PersonsID],
				P.[TerminationDate]
		FROM	Persons50 AS P
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				P.[TerminationDate]
		INSERT	INTO #tmpChange
		SELECT	P.[PersonsID],
				MAX(PC.[DataChangeDate])
		FROM	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
														AND EL.[LocationFlag] = 0
				INNER JOIN PersonCoverage50 AS PC		ON	PC.[mapJobsID]				=	P.[mapJobsID]
														AND	PC.[EmployersID]			=	P.[EmployersID]
														AND	PC.[PersonsID]				=	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON	PROD.[EmployersID]			=	PC.[EmployersID]
														AND	PROD.[ProductsID]			=	PC.[ProductsID]
														AND	PROD.[EmployerKey] 			IN 	('14', '92', '93', '94', '95', '96', '97')
				INNER JOIN camOptions AS OPT			ON	OPT.[EmployersID]			=	PC.[EmployersID]
														AND	OPT.[ProductsID]			=	PC.[ProductsID]
														AND	OPT.[OptionsID]				=	PC.[OptionsID]
		WHERE	P.[mapJobsID] = @intJobsID
		GROUP BY
				P.[PersonsID],
				PC.[DataChangeDate]
	END
	
UPDATE	DO
SET		[AssignmentDate]		=	t.[AssignmentDate]
FROM	DataOutPERAP01 AS DO
		INNER JOIN #tmpAssg AS t	ON	t.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
UPDATE	DO
SET		[CoverageBeginDate]		=	t.[CoverageBeginDate]
FROM	DataOutPERAP01 AS DO
		INNER JOIN #tmpBeg AS t	ON	t.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
UPDATE	DO
SET		[CoverageEndDate]		=	t.[CoverageEndDate]
FROM	DataOutPERAP01 AS DO
		INNER JOIN #tmpEnd AS t	ON	t.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
UPDATE	DO
SET		[DeathDate]		=	[dbo].[mapMaxDate](
												CAST(tD.[DeathDate] AS datetime),
												CAST(tT.[TerminationDate] AS datetime)
												)
FROM	DataOutPERAP01 AS DO
		INNER JOIN #tmpDeath 	AS tD	ON	tD.[PersonsID]	=	DO.[PersonsID]
		INNER JOIN #tmpTerm 	AS tT	ON	tT.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
UPDATE	DO
SET		[RejectedDate]		=	t.[DataChangeDate]
FROM	DataOutPERAP01 AS DO
		INNER JOIN #tmpChange AS t	ON	t.[PersonsID]	=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
UPDATE	DO
SET	
		[CoverageEndDate] 	= 	DATEADD(d, -1, CAST(CoverageBeginDate AS datetime))
FROM	DataOutPERAP01 AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DateCode] = 3
AND		[CoverageEndDate] IS NULL
UPDATE	DO
SET		[Date]	=	
			CASE [DateCode]
				WHEN '1' THEN [AssignmentDate]
				WHEN '2' THEN [CoverageBeginDate]
				WHEN '3' THEN [CoverageEndDate]
				WHEN '4' THEN [DeathDate]
				WHEN '5' THEN [RejectedDate]
				ELSE [Date]
			END
FROM	DataOutPERAP01 AS DO
WHERE	[mapJobsID] = @intJobsID
DROP TABLE #tmpAssg
DROP TABLE #tmpBeg
DROP TABLE #tmpEnd
DROP TABLE #tmpDeath
DROP TABLE #tmpTerm
DROP TABLE #tmpChange
SET	ANSI_WARNINGS ON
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
EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutPERAP01', 'MemberSSN'
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAP01', 'Date',	101
/**********************************************************************************************	
		InitialUserName
**********************************************************************************************/
DECLARE @DB_Inc 	varchar(20)
DECLARE @vcServer 	varchar(50)
DECLARE @vcDB 		varchar(50)
DECLARE @SQL 		varchar(1000)
DECLARE @SQL1 		nvarchar(1000)
DECLARE @paramdef 	nvarchar(1000)
SELECT	@vcServer 	= 	ServerName,
		@vcDB		=	DataBaseName
FROM	mapServerAddresses AS SA
		INNER JOIN mapJobs AS J	ON	J.[mapJobsID]	= 	@intJobsID
WHERE	SA.[mapServerAddressesID]	=	J.[SourceServerAddressID]
		
Set @SQL =  '
			Select 	@DB_Inc = IncCampusDatabaseName 
			from 	[' + @vcServer + '].[' + @vcDB + '].[dbo].[eeDatabaseName]
			'
Set @SQL1 = N'' + ltrim(@SQL)+''
Set @paramdef = N' @DB_Inc varchar(20) OutPut'
-- select @SQL1
EXEC sp_executesql @SQL1, @paramdef, @DB_Inc Output
SET @SQL = 
	'
	UPDATE	DO
	SET	
			[InitialUserName] = L.[ClientUserKey]
	FROM	DataOutPERAP01 AS DO
			INNER JOIN [' + @vcServer + '].[' + @DB_Inc + '].[dbo].[logon] AS L ON L.[UserName] = DO.[InitialUserName]
	WHERE 	DO.[mapJobsID] = ' + CAST(@intJobsID AS varchar)
	
	
-- PRINT @SQL
EXEC(@SQL)
IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END
	
/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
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
				Customized track changes
		**********************************************************************************************/
		UPDATE	DO
		SET		[ActionFlag] = 'C'
		FROM	DataOutPERAP01 AS DO
				INNER JOIN ArchiveDataOutPERAP01 AS ADO	ON	ADO.[mapJobsID]	=	DO.[mapJobsID]
														AND	ADO.[MapperID]	=	DO.[MapperID]
														AND	ADO.[DateCode]	!=	DO.[DateCode]
														AND	(
																(
																	ADO.[DateCode]	=	'1'	AND
																	DO.[DateCode]	IN	('2', '3', '4', '5')
																)	OR
																(
																	ADO.[DateCode]	=	'2'	AND
																	DO.[DateCode]	IN	('3', '4')
																)	OR
																(
																	ADO.[DateCode]	=	'3'	AND
																	DO.[DateCode]	IN	('1', '2')
																)	OR
																(
																	ADO.[DateCode]	!=	'4'	AND
																	DO.[DateCode]	=	'4'
																)	OR
																(
																	ADO.[DateCode]	=	'5'	AND
																	DO.[DateCode]	IN	('1', '2')
																)	
															)
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] IS NULL
		
		
		/**********************************************************************************************	
				Set Coverage End Date for termed records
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
						Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
	END
	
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
--	**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID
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
			WHEN 1 	THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 	THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 	THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 	THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 	THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 	THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 	THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 	THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 	THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
			WHEN 13 THEN 'Error There was a Problem with Updating IntialUserName.'
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
