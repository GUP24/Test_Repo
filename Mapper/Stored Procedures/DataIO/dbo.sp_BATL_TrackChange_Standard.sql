CREATE PROCEDURE [STAGE].[sp_BATL_TrackChange_Standard]
(
	@intClientID		as int,
	@intJobID			as int,
	@mapDirectionFlag	as smallint=0,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intPrintSQLOnly	as int
)

AS
BEGIN
/******************************************************************
Purpose	:	This Proc will run standard track change logic for a BATL job

Inputs	:	ClientID
			JobID
			mapDirectionFlag
			LoadLogID
			TestMode
			AuditMode
			Print SQL Only


Returns	:	None

Authors	:	Bobby Viall		09/28/2010

History:	G Finn			01/04/2011
			- Added Logic to Track Changes to use value in 'RestoreArchiveFromLoadLogID' registry key
			
			G Finn			01/12/2011
			- Bug Fix when excluding records based on No. Days to send terms
			
			G Finn			01/12/2011
			- Allow format selection for setting Term Date
			
			J Gannaway		05/06/2011
			- Changed varchar's that hold dynamic sql to varchar(MAX)
			- Incorporated the use of sp_PrintVarCharMax to PRINT out the varchar(MAX) variables as
			  PRINT truncates varchars at 8000 characters
			
			G Finn			QC#127476
			- Check the 'RestoreArchiveFromLoadLogID' Is Valid.
			- Clear the Archive Table once finished
			
			G Finn
			- Remove Clearing of Archive for use later in the job (QC#130497)
			
			J Gannaway		11/26/2014		QC# 198298
			- Added a check for sp_BATL_CustomTrackChange_UseTempTableForExcludeList registry key. This
			  key allows a job to specify whether to use a table variable or temp table for the
			  ExcludeList table in the dynamic SQL. If there are a large amount of data being inserted
			  into the ExcludeList table, a temporary table will generally perform better.
			- Formatted stored procedure

			Larry Huse 4/25/16 - QC 205127 - Removed @Logs table and changed the logging to the DataProcessMonitor to occur as each step is run.
							This will allow us to get accurate timings of the long running steps.

			Sean Macklin 20-Jun-2017 - Added logic to only link to MapFileLoadLog in ExcludeNDaysTerm logic if the ExcludeNDaysTerm value is greater than 1

Notes	:

Example	: EXEC dbo.[sp_BATL_TrackChange_Standard] @intClientID=7001,
				@intJobID=1495,
				@mapDirectionFlag=0,
				@intJobRunLogID =-1,
				@intTestMode=0,
				@intAuditMode=0,
				@intPrintSQLOnly=1

*******************************************************************/

DECLARE @intError int
DECLARE @varMessage varchar(2000)
DECLARE @varSPName varchar(100)
DECLARE @varLogMsg varchar(255)

DECLARE @vcRegValue varchar(255)
DECLARE @varParamList varchar(200)

DECLARE @intJobTypeID int
DECLARE @intArchiveLoadLogID int

DECLARE @iTableIncrement int
DECLARE @iTableCount int
DECLARE @iLogRowIncrement int
DECLARE @iLogRowCount int
DECLARE @intmapTableId int

DECLARE @varTableName varchar(100)
DECLARE @varArchiveTableName varchar(100)
DECLARE @varHistoryTableName varchar(100)
DECLARE @varJoinClause varchar(300)
DECLARE @varmapRecordType varchar(10)
DECLARE @varNewFlag char(5)
DECLARE @varChangedFlag char(5)
DECLARE @varTermedFlag char(5)
DECLARE @varTermedChangedFlag char(5)

DECLARE @varTermDateFieldName varchar(100)
DECLARE @varTermDateSourceName varchar(100)
DECLARE @varTermDateSourceFieldName varchar(100)
DECLARE @varTermDateSourceJoinClause varchar(300)
DECLARE @varUseTempTableForExcludeList varchar(255)

DECLARE @intFileFormatID int
DECLARE @iTermDateAddDays int
DECLARE @iIncludeNDaysTermed int

DECLARE @iTermDateForNulls smallint
DECLARE @iTermDateFormat int

DECLARE @bAddBackTerm bit
DECLARE @bAddBackTermChange bit
DECLARE @bExcludeFutureTerms bit
DECLARE @bExcludeNewRecords bit
DECLARE @bExcludeNewTermedRecords bit
DECLARE @bUpdateTermDate bit

DECLARE @varUpdateStatement varchar(MAX)
DECLARE @varUpdateStatement1 varchar(MAX)
DECLARE @varUpdateStatement2 varchar(MAX)

DECLARE @varSQLDel VARCHAR(MAX)
DECLARE @varSQLIns VARCHAR(MAX)

/*
 DECLARE @intClientID int
 DECLARE @intJobID int
 DECLARE @intJobRunLogID int
 DECLARE @intTestMode int
 DECLARE @intAuditMode int
 DECLARE @mapDirectionFlag smallint

 SET @intClientID = xx
 SET @intJobID = xxx
 SET @intJobRunLogID = -1
 SET @intTestMode = 1
 SET @intAuditMode = 0
 SET @mapDirectionFlag=0

*/

SET NOCOUNT ON

--Create a table variable to hold log messages
--DECLARE @Logs TABLE (ID int IDENTITY(1,1), Msg VARCHAR(200))

DECLARE @TablesToTrack TABLE
(
	Id int IDENTITY(1,1),
	mapTableId int,
	TableName varchar(100),
	mapFileFormatID int,
	mapRecordType varchar(10),
	ArchiveTableName varchar(100),
	HistoryTableName varchar(100),
	NewFlag char(5),
	ChangedFlag char(5),
	TermedFlag char(5),
	TermedChangedFlag char(5),
	AddBackTerm bit,
	AddBackTermChange bit,
	ExcludeFutureTerms bit,
	ExcludeNewRecords bit,
	ExcludeNewTermedRecords bit,
	IncludeNDaysTermed int,
	JoinClause varchar(300),
	UpdateTermDate bit,
	TermDateFieldName varchar(100),
	TermDateSourceName varchar(100),
	TermDateSourceFieldName varchar(100),
	TermDateSourceJoinClause varchar(100),
	TermDateAddDays int,
	TermDateForNulls smallint,
	TermDateFormat int
)

SET @varSPName  = OBJECT_NAME(@@PROCID)

BEGIN TRY

/*************************************************************************
 GET JOB PARAMETERS
*************************************************************************/

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)

--INSERT INTO @Logs Values ('Get Job Parameters:RestoreArchiveFromLoadLogID:' + CAST(@intArchiveLoadLogID AS VARCHAR))
	select @varLogMsg = 'Get Job Parameters:RestoreArchiveFromLoadLogID:' + CAST(@intArchiveLoadLogID AS VARCHAR)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1

EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'sp_BATL_CustomTrackChange_UseTempTableForExcludeList',
							@vcRegValue OUTPUT

SET @varUseTempTableForExcludeList = ISNULL(@vcRegValue,'0')

--INSERT INTO @Logs Values ('Get Job Parameters:UseTempTableForExcludeList:' + @varUseTempTableForExcludeList)
	select @varLogMsg = 'Get Job Parameters:UseTempTableForExcludeList:' + @varUseTempTableForExcludeList
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
/*************************************************************************
 Fill Table with all tables to perform track changes on
*************************************************************************/

INSERT INTO @TablesToTrack
SELECT
	MT.[mapTablesID],
	MT.[TableName],
	MJTC.[mapFileFormatID],
	MJTC.[mapRecordType],
	MT.[ArchiveTableName],
	MT.[HistoryTableName],
	MJTC.[NewFlag],
	MJTC.[ChangedFlag],
	MJTC.[TermedFlag],
	MJTC.[TermedChangedFlag],
	MJTC.[AddBackTerm],
	MJTC.[AddBackTermChange],
	MJTC.[ExcludeFutureTerms],
	MJTC.[ExcludeNewRecords],
	MJTC.[ExcludeNewTermedRecords],
	MJTC.[IncludeNDaysTermed],
	MJTC.[ArchiveJoinClause],
	MJTC.[UpdateTermDate],
	MJTC.[TermDateFieldName],
	MJTC.[TermDateSourceName],
	MJTC.[TermDateSourceFieldName],
	MJTC.[TermDateSourceJoinClause],
	MJTC.[TermDateAddDays],
	MJTC.[TermDateForNulls],
	MJTC.[TermDateFormat]
FROM
	mapJobsTrackChanges MJTC
INNER JOIN
	[mapTables] AS MT ON MJTC.[mapTablesID] = MT.MapTablesId
WHERE
	MJTC.mapJobsID=@intJobID

SET @iTableCount =@@RowCount

--INSERT INTO @Logs Values ('Determine all Tables to Track')
	select @varLogMsg = 'Determine all Tables to Track'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1

SET @iTableIncrement=0
BEGIN TRANSACTION
--Loop Through all the Tables and perform the Track Changes Logic.
WHILE (@iTableIncrement < @iTableCount)
BEGIN
	
	SET @iTableIncrement = @iTableIncrement + 1

	--Get the Table Details
	SELECT
		@intmapTableId = T.[mapTableId],
		@varTableName = T.[TableName],
		@varArchiveTableName = T.[ArchiveTableName],
		@varHistoryTableName = T.[HistoryTableName],
		@intFileFormatID = T.[mapFileFormatID],
		@varmapRecordType = T.[mapRecordType],
		@varNewFlag = T.NewFlag,
		@varChangedFlag = T.ChangedFlag,
		@varTermedFlag = T.TermedFlag,
		@varTermedChangedFlag = T.TermedChangedFlag,
		@bAddBackTerm = T.AddBackTerm,
		@bAddBackTermChange = T.AddBackTermChange,
		@bExcludeFutureTerms = T.ExcludeFutureTerms,
		@bExcludeNewRecords = T.ExcludeNewRecords,
		@bExcludeNewTermedRecords = T.ExcludeNewTermedRecords,
		@iIncludeNDaysTermed = T.[IncludeNDaysTermed],
		@varJoinClause = T.JoinClause,
		@bUpdateTermDate = T.UpdateTermDate,
		@varTermDateFieldName = T.TermDateFieldName,
		@varTermDateSourceName = T.TermDateSourceName,
		@varTermDateSourceFieldName = T.TermDateSourceFieldName,
		@varTermDateSourceJoinClause = T.TermDateSourceJoinClause,
		@iTermDateAddDays = T.TermDateAddDays,
		@iTermDateForNulls = T.TermDateForNulls,
		@iTermDateFormat = T.TermDateFormat

	FROM
		@TablesToTrack AS T
	WHERE
		T.ID= @iTableIncrement
		
	/***********************************************************
		Track Changes
	***********************************************************/
	--INSERT INTO @Logs Values ('Track Changes beginning for Table: ' + @varTableName )
	
	select @varLogMsg = 'Track Changes beginning for Table: ' + @varTableName + ' and file format: ' + cast(@intFileFormatID as varchar)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
	/*********************************************************
		Flag the New/Termed/Changed/ChangedTermed Records
	**********************************************************/

	IF (@intArchiveLoadLogID<>-1 AND NOT EXISTS(Select TOP 1 * FROM mapJobsLog WHERE mapFileLoadLogID= @intArchiveLoadLogID AND mapJobsId =@intJobID ) )
		RAISERROR('The RestoreArchiveFromLoadLogId is invalid!',16,1)

	SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)

	IF @intArchiveLoadLogID=-1
		SET @varSQLIns = ''
	ELSE
		SET @varSQLIns = 'INSERT INTO ' + @varArchiveTableName + ' SELECT * FROM ' + @varHistoryTableName + ' WHERE mapArchiveBeginLogID<=' + CAST(@intArchiveLoadLogID as varchar) + ' AND mapArchiveEndLogID>=' + CAST(@intArchiveLoadLogID as varchar)
		+ ' AND mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar) + ' AND mapJobId=' + CAST(@intJobID as varchar)

	IF (@intPrintSQLOnly = 1)
	BEGIN
		EXEC sp_PrintVarCharMax @varSQLDel
		EXEC sp_PrintVarCharMax @varSQLIns
	END
	ELSE
	BEGIN
		EXEC (@varSQLDel)
		EXEC (@varSQLIns)
	END

	EXEC sp_BATL_MarkActionFlags
		@intClientID,
		@intJobID,
		@mapDirectionFlag,
		@intmapTableId,
		@intFileFormatID,
		@varmapRecordType,
		@varTableName,
		@varArchiveTableName,
		@varNewFlag,
		@varChangedFlag,
		@varTermedFlag,
		@varTermedChangedFlag,
		@bAddBackTerm,
		@bAddBackTermChange,
		@varJoinClause,
		@intPrintSQLOnly

	--INSERT INTO @Logs Values ('sp_BATL_MarkActionFlags Finished')
	select @varLogMsg = 'sp_BATL_MarkActionFlags Finished'
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1

	/**********************************************************************************************
		Set Coverage End Date for termed records
	**********************************************************************************************/

	IF (@bUpdateTermDate=1)
	BEGIN
		--If a lookup table has been specified then join to the table
		IF ISNULL(@varTermDateSourceName,'') <> ''
		BEGIN
			SET @varUpdateStatement = 'UPDATE A SET ' + @varTermDateFieldName + '='
			SET @varUpdateStatement = @varUpdateStatement + 'CONVERT(VARCHAR (10),DATEADD(day,' + ISNULL(CAST(@iTermDateAddDays AS VARCHAR(10)),'0')
			SET @varUpdateStatement = @varUpdateStatement + ',B.' + @varTermDateSourceFieldName + '),' + ISNULL(CAST(@iTermDateFormat AS varchar),'101') + ')' + ' FROM ' + @varTableName + ' AS A'
			SET @varUpdateStatement = @varUpdateStatement + ' INNER JOIN ' + @varTermDateSourceName + ' AS B'
			SET @varUpdateStatement = @varUpdateStatement + ' ON ' + @varTermDateSourceJoinClause
			SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.mapJobID=' + CAST(@intJobID as varchar)
			SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)
			SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapActionCode=''' + ISNULL(RTRIM(@varTermedFlag),'T') + ''''			
			IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''
				
			IF (@intPrintSQLOnly = 0)
			BEGIN
				EXEC (@varUpdateStatement)
				--INSERT INTO @Logs Values ('Update Termination Dates Finished')
				select @varLogMsg = 'Update Termination Dates Finished'
				EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
			END
			ELSE
			BEGIN
				EXEC sp_PrintVarCharMax @varUpdateStatement
			END
		END

		IF ISNULL(@iTermDateForNulls,'0')> 0
		BEGIN
			SET @varUpdateStatement = 'UPDATE A SET ' + @varTermDateFieldName + '='
			SET @varUpdateStatement = @varUpdateStatement + ' dbo.mapGetBusinessDate(' + CAST(@iTermDateForNulls as varchar) + ',' + ISNULL(CAST(@iTermDateFormat AS varchar),'101') + ')'
			SET @varUpdateStatement = @varUpdateStatement + ' FROM ' + @varTableName + ' AS A'
			SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.mapActionCode=''' + ISNULL(RTRIM(@varTermedFlag),'T') + ''''
			SET @varUpdateStatement = @varUpdateStatement + ' AND A.' + @varTermDateFieldName + ' IS NULL'
			SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapJobID=' + CAST(@intJobID as varchar)
			SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)			
			IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''
				
			IF (@intPrintSQLOnly = 0)
			BEGIN
				EXEC (@varUpdateStatement)
				--INSERT INTO @Logs Values ('Update Blank Termination Dates')
				select @varLogMsg = 'Update Blank Termination Dates'
				EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
			END
			ELSE
			BEGIN
				EXEC sp_PrintVarCharMax @varUpdateStatement
			END			
		END		
	END

	/**********************************************************************************************
		Exclude New Records
	**********************************************************************************************/

	IF (@bExcludeNewRecords=1)
	BEGIN
		SET @varUpdateStatement = 'UPDATE A SET mapErrorCode=95 '
		SET @varUpdateStatement = @varUpdateStatement + ' FROM ' + @varTableName + ' AS A'
		SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.mapActionCode=''' + ISNULL(RTRIM(@varNewFlag),'N') + ''''
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapErrorCode IS NULL'
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapJobID=' + CAST(@intJobID as varchar)
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)
		IF (ISNULL(@varmapRecordType,'') <> '')	SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''

		IF (@intPrintSQLOnly = 0)
		BEGIN
			EXEC (@varUpdateStatement)
			--INSERT INTO @Logs Values ('Exclude New Records Finished')
			select @varLogMsg = 'Exclude New Records Finished'
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
		END
		ELSE
		BEGIN
			EXEC sp_PrintVarCharMax @varUpdateStatement
		END		
	END

	/**********************************************************************************************
		Exclude New Termed Records - Termed records are any records which have a Term Date <=Today's Date
	/ **********************************************************************************************/

	IF (@bExcludeNewTermedRecords=1)
	BEGIN
		SET @varUpdateStatement = 'UPDATE A SET mapErrorCode=96'
		SET @varUpdateStatement = @varUpdateStatement + ' FROM ' + @varTableName + ' AS A'
		SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.mapActionCode=''' + ISNULL(RTRIM(@varNewFlag),'N') + ''''
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.' + @varTermDateFieldName + '<=GetDate()'
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapErrorCode IS NULL'
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapJobID=' + CAST(@intJobID as varchar)
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)
		IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''

		IF (@intPrintSQLOnly = 0)
		BEGIN
			EXEC (@varUpdateStatement)
			--INSERT INTO @Logs Values ('Exclude New Termed Records Finished')
			select @varLogMsg = 'Exclude New Termed Records Finished'
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
		END
		ELSE
		BEGIN
			EXEC sp_PrintVarCharMax @varUpdateStatement
		END
	END

	/**********************************************************************************************
		Exclude Future Terms -Termed records are any records which have a Term Date > Today's Date
	/ **********************************************************************************************/

	IF (@bExcludeFutureTerms=1)
	BEGIN
		SET @varUpdateStatement = 'UPDATE A SET mapErrorCode=97'
		SET @varUpdateStatement = @varUpdateStatement + ' FROM ' + @varTableName + ' AS A'
		SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.' + @varTermDateFieldName + '>GetDate()'
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapErrorCode IS NULL'
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapJobID=' + CAST(@intJobID as varchar)
		SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)
		IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''

		IF (@intPrintSQLOnly = 0)
		BEGIN
			EXEC (@varUpdateStatement)
			--INSERT INTO @Logs Values ('Exclude Future Terms Finished')
			select @varLogMsg = 'Exclude Future Terms Finished'
			EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
		END
		ELSE
		BEGIN
			EXEC sp_PrintVarCharMax @varUpdateStatement
		END
	END

	/**********************************************************************************************
		Exclude Termed Records because they should only be sent for X Number of days
	/ **********************************************************************************************/

	IF (@varUseTempTableForExcludeList = '1')
	BEGIN
		SET @varUpdateStatement1 =' CREATE TABLE #ExcludeList (mapRecordID bigint PRIMARY KEY)'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' INSERT INTO #ExcludeList'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' SELECT A.MapRecordID '
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' FROM ' + @varTableName + ' AS A'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' INNER JOIN ' + @varArchiveTableName + ' AS B'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' ON ' + @varJoinClause
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapActionCode=B.mapActionCode'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapJobID=B.mapJobID '
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapDirectionFlag=B.mapDirectionFlag'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=B.mapRecordType'
		IF (ISNULL(@iIncludeNDaysTermed,0) > 0)
		BEGIN
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' INNER JOIN MapFileLoadLog AS C '
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' ON C.MapFileLoadLogId >= B.mapArchiveBeginLogId'
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.MapFileLoadLogId <= B.mapArchiveEndLogId'
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.mapJobsId <= B.mapJobId'
		END
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' WHERE A.mapDirectionFlag=' + CAST(@mapDirectionFlag AS VARCHAR)
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapActionCode=''' + ISNULL(RTRIM(@varTermedFlag),'T') + ''''
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapJobId=' + CAST(@intJobId AS VARCHAR)
		
		IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=''' + @varmapRecordType + ''''
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' GROUP BY A.MapRecordID '
		IF (ISNULL(@iIncludeNDaysTermed,0) > 0)	SET @varUpdateStatement1 = @varUpdateStatement1 + ' HAVING COUNT(MapFileLoadLogId) >=' + CAST(ISNULL(@iIncludeNDaysTermed,'0') as varchar)

		SET @varUpdateStatement2 = 'UPDATE A SET mapErrorCode=98 '
		SET @varUpdateStatement2 = @varUpdateStatement2 + ' FROM ' + @varTableName + ' AS A'
		SET @varUpdateStatement2 = @varUpdateStatement2 + ' INNER JOIN #ExcludeList AS B'
		SET @varUpdateStatement2 = @varUpdateStatement2 + ' ON A.mapRecordID = B.mapRecordID; DROP TABLE #ExcludeList'
	END
	ELSE
	BEGIN
		SET @varUpdateStatement1 =' DECLARE @ExcludeList TABLE (mapRecordID bigint)'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' INSERT INTO @ExcludeList'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' SELECT A.MapRecordID '
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' FROM ' + @varTableName + ' AS A'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' INNER JOIN ' + @varArchiveTableName + ' AS B'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' ON ' + @varJoinClause
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapActionCode=B.mapActionCode'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapJobID=B.mapJobID '
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapDirectionFlag=B.mapDirectionFlag'
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=B.mapRecordType'
		IF (ISNULL(@iIncludeNDaysTermed,0) > 0)
		BEGIN
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' INNER JOIN MapFileLoadLog AS C '
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' ON C.MapFileLoadLogId >= B.mapArchiveBeginLogId'
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.MapFileLoadLogId <= B.mapArchiveEndLogId'
			SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.mapJobsId <= B.mapJobId'
		END
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' WHERE A.mapDirectionFlag=' + CAST(@mapDirectionFlag AS VARCHAR)
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapActionCode=''' + ISNULL(RTRIM(@varTermedFlag),'T') + ''''
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapJobId=' + CAST(@intJobId AS VARCHAR)
		
		IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=''' + @varmapRecordType + ''''
		SET @varUpdateStatement1 = @varUpdateStatement1 + ' GROUP BY A.MapRecordID'
		IF (ISNULL(@iIncludeNDaysTermed,0) > 0) SET @varUpdateStatement1 = @varUpdateStatement1 + ' HAVING COUNT(MapFileLoadLogId) >=' + CAST(ISNULL(@iIncludeNDaysTermed,'0') as varchar)

		SET @varUpdateStatement2 = 'UPDATE A SET mapErrorCode=98 '
		SET @varUpdateStatement2 = @varUpdateStatement2 + ' FROM ' + @varTableName + ' AS A'
		SET @varUpdateStatement2 = @varUpdateStatement2 + ' INNER JOIN @ExcludeList AS B'
		SET @varUpdateStatement2 = @varUpdateStatement2 + ' ON A.mapRecordID = B.mapRecordID '
	END

	IF (@intPrintSQLOnly = 0)
	BEGIN
		EXEC (@varUpdateStatement1 + ' ' + @varUpdateStatement2)
		--INSERT INTO @Logs Values ('Exclude N Days Termed')
		select @varLogMsg = 'Exclude N Days Termed'
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
	END
	ELSE
	BEGIN
		EXEC sp_PrintVarCharMax @varUpdateStatement1
		EXEC sp_PrintVarCharMax @varUpdateStatement2
	END

END

END TRY

BEGIN CATCH

	IF @@TRANCOUNT >0 ROLLBACK TRANSACTION

	--Get the SP Name from OBJECT_NAME(@@PROCID)
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	RAISERROR(@varMessage, 16, 1)

END CATCH;

IF @@TRANCOUNT >0 COMMIT TRANSACTION

--SET @iLogRowCount =(Select COUNT(*) FROM @Logs)
--SET @iLogRowIncrement=0

----Loop Through all the Log Messages and insert into database
--WHILE (@iLogRowIncrement < @iLogRowCount)
--BEGIN
--	SET @iLogRowIncrement = @iLogRowIncrement + 1
--	SET @varLogMsg = (Select Msg from @Logs Where Id=@iLogRowIncrement)
--	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1
--END

END

GO

EXEC DBA.StageToDBO

GO