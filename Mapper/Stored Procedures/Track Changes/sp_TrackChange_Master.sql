CREATE PROCEDURE [STAGE].[sp_TrackChange_Master]                  
        (                    
          @intClientID   as int,                     
          @intJobID    as int, 
          @intJobQueueID  as int, 
          @intPrintSQLOnly   as int =0               
                         
        )                    
                  
                  
AS                  
BEGIN                
/******************************************************************                  
Purpose :  This Proc will run standard track change logic for a job                  
                  
Inputs  :   
	ClientID                  
	JobID                  
    JobQueueID   
   Print SQL Only                
                    
                  
Returns :   None                  
                  
Authors : Gaye Finn - new Version
                
Example: EXEC dbo.[sp_TrackChange_Master] @intClientID=7001,                 
              @intJobID=1495,  
              @intJobQueueID =-1, 
              @intPrintSQLOnly=1                
                              
*******************************************************************/                  
                  
DECLARE @intError     int                  
DECLARE @varMessage     varchar(2000)                  
DECLARE @varSPName     varchar(100)                  
DECLARE @varLogMsg     varchar(255)                  
                  
DECLARE @vcRegValue     varchar(255)                  
DECLARE @varParamList    varchar(200)                  
                
              
DECLARE @intArchiveQueueID  int                
                  
DECLARE @iTableIncrement   int                  
DECLARE @iTableCount    int                  
DECLARE @iLogRowIncrement   int                  
DECLARE @iLogRowCount    int                  
DECLARE @intmapTableId    int                  
                
DECLARE @varTableName    varchar(100)                  
DECLARE @varArchiveTableName  varchar(100)                  
DECLARE @varHistoryTableName  varchar(100)                
DECLARE @varJoinClause    varchar(300)                  
DECLARE @varmapRecordType   varchar(10)                
DECLARE @varNewFlag     char(5)                
DECLARE @varChangedFlag    char(5)                
DECLARE @varTermedFlag    char(5)                
DECLARE @varTermedChangedFlag  char(5)                
                
DECLARE @varTermDateFieldName   varchar(100)                  
DECLARE @varTermDateSourceName   varchar(100)                 
DECLARE @varTermDateSourceFieldName  varchar(100)                  
DECLARE @varTermDateSourceJoinClause varchar(300)                 
                
DECLARE @intFileFormatID   int                
DECLARE @iTermDateAddDays   int                
DECLARE @iIncludeNDaysTermed  int                
                
DECLARE @iTermDateForNulls   smallint                  
DECLARE @iTermDateFormat   int                  
                
DECLARE @bAddBackTerm    bit                  
DECLARE @bAddBackTermChange   bit                  
DECLARE @bExcludeFutureTerms  bit                 
DECLARE @bExcludeNewRecords   bit                 
DECLARE @bExcludeNewTermedRecords bit        
DECLARE @bUpdateTermDate   bit                  
                
DECLARE @varUpdateStatement   varchar(MAX)                
DECLARE @varUpdateStatement1  varchar(MAX)                
DECLARE @varUpdateStatement2  varchar(MAX)                
                  
DECLARE @varSQLDel VARCHAR(MAX)                
DECLARE @varSQLIns VARCHAR(MAX)                
                
/*                  
 DECLARE @intClientID  int                  
 DECLARE @intJobID   int                  
 DECLARE @intJobQueueID  int                  
       
                  
 SET  @intClientID  = xx                 
 SET  @intJobID    = xxx                  
 SET  @intJobQueueID  = -1                  
                
                   
*/                  
                  
                  
SET NOCOUNT ON                  
                
                
--Create a table variable to hold log messages                
DECLARE @Logs TABLE (ID int IDENTITY(1,1), Msg VARCHAR(200))                
                 
                 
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
                                             
                  
                  
BEGIN TRY                  
                  
                  
SELECT @varSPName = OBJECT_NAME(@@PROCID)                   
                
/*************************************************************************                
 GET JOB PARAMETERS                
*************************************************************************/                
                                  
                
                
EXEC sp_mapGetDBRegValue @intClientID,                 
       @intJobID,                 
       'ArchiveQueueID',                
       @vcRegValue OUTPUT                
                       
SET  @intArchiveQueueID = ISNULL(@vcRegValue,-1)                
                
INSERT INTO @Logs Values ('Get Job Parameters:ArchiveQueueID:' + CAST(@intArchiveQueueID AS VARCHAR))                
                  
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
                  
INSERT INTO @Logs Values ('Determine all Tables to Track')                
                
SET @iTableIncrement=0   
               
BEGIN TRANSACTION                  
--Loop Through all the Tables and perform the Track Changes Logic.                  
WHILE (@iTableIncrement < @iTableCount)                  
 BEGIN                 
                
                
  SET @iTableIncrement = @iTableIncrement + 1                  
                    
                  
   --Get the Table Details                  
SELECT                    
	@intmapTableId     =    T.[mapTableId],             
	@varTableName     =    T.[TableName],                   
	@varArchiveTableName   =    T.[ArchiveTableName],                 
	@varHistoryTableName   =    T.[HistoryTableName],                 
	@intFileFormatID    =  T.[mapFileFormatID],                
	@varmapRecordType    =    T.[mapRecordType],                
	@varNewFlag     =    T.NewFlag,                   
	@varChangedFlag    =    T.ChangedFlag,                   
	@varTermedFlag     =    T.TermedFlag,                   
	@varTermedChangedFlag   =    T.TermedChangedFlag,                   
	@bAddBackTerm     =    T.AddBackTerm,                  
	@bAddBackTermChange   =    T.AddBackTermChange,                  
	@bExcludeFutureTerms   =    T.ExcludeFutureTerms,                  
	@bExcludeNewRecords   =    T.ExcludeNewRecords,                  
	@bExcludeNewTermedRecords  =    T.ExcludeNewTermedRecords,                  
	@iIncludeNDaysTermed   =  T.[IncludeNDaysTermed],                  
	@varJoinClause     =  T.JoinClause,                  
	@bUpdateTermDate    =  T.UpdateTermDate,                  
	@varTermDateFieldName   =  T.TermDateFieldName,                
	@varTermDateSourceName   =  T.TermDateSourceName,                   
	@varTermDateSourceFieldName =    T.TermDateSourceFieldName,                
	@varTermDateSourceJoinClause =    T.TermDateSourceJoinClause,                
	@iTermDateAddDays    =  T.TermDateAddDays,                
	@iTermDateForNulls    =  T.TermDateForNulls,                
	@iTermDateFormat    =  T.TermDateFormat     
FROM                    
	@TablesToTrack AS T                  
WHERE                    
	T.ID= @iTableIncrement                  
           
                  
INSERT INTO @Logs Values ('Track Changes beginning for Table: ' + @varTableName )                 
              
           
IF (@intArchiveQueueID<>-1 AND  NOT EXISTS(Select TOP 1 * FROM mapJobsQueue WHERE mapJobsQueueID= @intArchiveQueueID AND mapJobsId =@intJobID ) )                    
	RAISERROR('The ArchiveQueueID is invalid!',16,1)                   
               
                       
SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar)   
                
IF @intArchiveQueueID=-1                 
 SET @varSQLIns = ''                
ELSE                
 SET @varSQLIns = 
				'INSERT INTO ' + @varArchiveTableName + 
				' SELECT * FROM ' + @varHistoryTableName + 
				' WHERE mapArchiveBeginQueueID<=' + CAST(@intArchiveQueueID as varchar) + 
				' AND mapArchiveEndQueueID>=' + CAST(@intArchiveQueueID as varchar)   +
				' AND mapJobId=' + CAST(@intJobID as varchar)          
                
                
                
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
                
                
 /*********************************************************                  
 Flag the New/Termed/Changed/ChangedTermed Records                   
**********************************************************/                  
EXEC sp_MarkActionFlags_Master                    
	@intClientID,                   
	@intJobID,                   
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
                    
  INSERT INTO @Logs Values ('p_MarkActionFlags_Master Finished')                 
                
                    
                  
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
   SET @varUpdateStatement = @varUpdateStatement + ',B.' + @varTermDateSourceFieldName  + '),' +  ISNULL(CAST(@iTermDateFormat AS varchar),'101') + ')' + ' FROM ' + @varTableName + ' AS A'                
   SET @varUpdateStatement = @varUpdateStatement + ' INNER JOIN ' + @varTermDateSourceName + ' AS B'                
   SET @varUpdateStatement = @varUpdateStatement + ' ON ' + @varTermDateSourceJoinClause                 
   SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.mapJobID=' + CAST(@intJobID as varchar)                
    SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapIsTermed=1'               
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''                
   IF (@intPrintSQLOnly = 0)                  
    BEGIN                
     EXEC (@varUpdateStatement)                
     INSERT INTO @Logs Values ('Update Termination Dates Finished')                 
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
    SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.mapIsTermed=1'                
    SET @varUpdateStatement = @varUpdateStatement + ' AND A.' + @varTermDateFieldName + ' IS NULL'                
    SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapJobID=' + CAST(@intJobID as varchar)                
      IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''                
                    
                
                
   IF (@intPrintSQLOnly = 0)                  
    BEGIN                
     EXEC (@varUpdateStatement)                
     INSERT INTO @Logs Values ('Update Blank Termination Dates')                 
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
      IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''                
                
   IF (@intPrintSQLOnly = 0)                  
    BEGIN                
     EXEC (@varUpdateStatement)                
     INSERT INTO @Logs Values ('Exclude New Records Finished')                 
    END                
   ELSE                
    BEGIN                
     EXEC sp_PrintVarCharMax @varUpdateStatement                
    END                
                
                
                
   END                
                   
                
/**********************************************************************************************                   
       Exclude New Termed Records 
/ **********************************************************************************************/                  
                  
IF (@bExcludeNewTermedRecords=1)                  
   BEGIN                
                   
   SET @varUpdateStatement = 'UPDATE A SET mapErrorCode=96'                
   SET @varUpdateStatement = @varUpdateStatement + ' FROM ' + @varTableName + ' AS A'                
   SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.mapActionCode=''' + ISNULL(RTRIM(@varNewFlag),'N') + ''''                
   SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapIsTermed=1'                
   SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapErrorCode IS NULL'                
   SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapJobID=' + CAST(@intJobID as varchar)                
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''                
                     
                
   IF (@intPrintSQLOnly = 0)                  
    BEGIN                
     EXEC (@varUpdateStatement)                
     INSERT INTO @Logs Values ('Exclude New Termed Records Finished')                 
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
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''                
                   
                  
                
   IF (@intPrintSQLOnly = 0)                  
    BEGIN                
     EXEC (@varUpdateStatement)                
     INSERT INTO @Logs Values ('Exclude Future Terms Finished')                 
    END                
   ELSE                
    BEGIN                
     EXEC sp_PrintVarCharMax @varUpdateStatement                
    END                
                
                
                
   END                
                
                
                
                
                
                
/**********************************************************************************************                   
       Exclude Termed Records because they should only be sent for X Number of days                
/ **********************************************************************************************/                  
                  
                  
   SET @varUpdateStatement1 =' DECLARE @ExcludeList TABLE (mapRecordID bigint)'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' INSERT INTO @ExcludeList'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' SELECT A.MapRecordID '                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' FROM ' + @varTableName + ' AS A'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' INNER JOIN ' + @varArchiveTableName + ' AS B'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' ON ' + @varJoinClause                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapActionCode=B.mapActionCode'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapJobID=B.mapJobID '  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=B.mapRecordType'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' INNER JOIN MapJobsQueue AS C '                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' ON C.mapJobsQueueId >= B.mapArchiveBeginQueueId'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.mapJobsQueueId <= B.mapArchiveEndQueueId'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.mapJobsId <= B.mapJobId'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' WHERE A.mapIsTermed=1'                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapJobId=' +  CAST(@intJobId AS VARCHAR)                
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=''' + @varmapRecordType + ''''                
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' GROUP BY A.MapRecordID HAVING COUNT(mapJobsQueueId) >=' + CAST(ISNULL(@iIncludeNDaysTermed,'0') as varchar)                
                
                
   SET @varUpdateStatement2 = 'UPDATE A SET mapErrorCode=98 '                
   SET @varUpdateStatement2 = @varUpdateStatement2 + ' FROM ' + @varTableName + ' AS A'                
   SET @varUpdateStatement2 = @varUpdateStatement2 + ' INNER JOIN @ExcludeList AS B'                
   SET @varUpdateStatement2 = @varUpdateStatement2 + ' ON A.mapRecordID = B.mapRecordID '                
                  
                   
                
  IF (@intPrintSQLOnly = 0)                  
  BEGIN                
                   
   EXEC (@varUpdateStatement1 + ' ' + @varUpdateStatement2)                
   INSERT INTO @Logs Values ('Exclude N Days Termed')                 
              
                   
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
                
       --Get the SP Name                  
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                  
                  
   -- Store the Error Message in the var                  
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                  
                     
   --This will Raise the Error with the SP Name :: Error Message Set Above                  
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                  
                     
   /*************************************************************************                  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
   *************************************************************************/                  
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, 'Error', @varMessage, 0 ,0                  
                     
                     
   RAISERROR(@varMessage, 16, 1)                  
                  
                     
END CATCH;                  
                  
                
 IF @@TRANCOUNT >0 COMMIT TRANSACTION                
                
 SET @iLogRowCount =(Select COUNT(*) FROM @Logs)                
 SET @iLogRowIncrement=0                
                
 --Loop Through all the Log Messages and insert into database                
  WHILE (@iLogRowIncrement < @iLogRowCount)                
   BEGIN                
    SET @iLogRowIncrement = @iLogRowIncrement + 1                
    SET @varLogMsg = (Select Msg from @Logs Where Id=@iLogRowIncrement)                
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobQueueID, 0, @varSPName,  @varLogMsg, 1                
   END                
                
                 
                 
END 

go
dba.stagetodbo
go
