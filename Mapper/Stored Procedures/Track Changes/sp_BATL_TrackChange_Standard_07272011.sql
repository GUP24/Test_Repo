CREATE PROCEDURE [dbo].[sp_BATL_TrackChange_Standard_07272011]    
        (      
          @intClientID   as int,       
          @intJobID    as int,   
    @mapDirectionFlag  as smallint=0,         
          @intJobRunLogID  as int,      
          @intTestMode   as int,      
          @intAuditMode   as int,  
    @intPrintSQLOnly   as int  
           
        )      
    
    
AS    
BEGIN  
/******************************************************************    
Purpose :  This Proc will run standard track change logic for a BATL job    
    
Inputs  :   ClientID    
   JobID    
   mapDirectionFlag  
   LoadLogID    
   TestMode    
   AuditMode    
   Print SQL Only  
      
    
Returns :   None    
    
Authors : Bobby Viall   09/28/2010    
    
History:    G Finn    01/04/2011  
   - Added Logic to Track Changes to use value in 'RestoreArchiveFromLoadLogID' registry key   
   G Finn    01/12/2011  
   - Bug Fix when excluding records based on No. Days to send terms  
   G Finn    01/12/2011  
   - Allow format selection for setting Term Date  
Notes:     
  
Example: EXEC dbo.[sp_BATL_TrackChange_Standard] @intClientID=7001,   
              @intJobID=1495,   
              @mapDirectionFlag=0,  
              @intJobRunLogID =-1,  
              @intTestMode=0,  
              @intAuditMode=0,  
              @intPrintSQLOnly=1  
                
*******************************************************************/    
    
DECLARE @intError     int    
DECLARE @varMessage     varchar(2000)    
DECLARE @varSPName     varchar(100)    
DECLARE @varLogMsg     varchar(255)    
    
DECLARE @vcRegValue     varchar(255)    
DECLARE @varParamList    varchar(200)    
  
DECLARE @intJobTypeID    int    
DECLARE @intArchiveLoadLogID  int  
    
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
  
DECLARE @varUpdateStatement   varchar(8000)  
DECLARE @varUpdateStatement1  varchar(8000)  
DECLARE @varUpdateStatement2  varchar(8000)  
    
DECLARE @varSQLDel VARCHAR(8000)  
DECLARE @varSQLIns VARCHAR(8000)  
  
/*    
 DECLARE @intClientID  int    
 DECLARE @intJobID   int    
 DECLARE @intJobRunLogID  int    
 DECLARE @intTestMode  int    
 DECLARE @intAuditMode  int    
 DECLARE @mapDirectionFlag smallint  
    
 SET  @intClientID  = xx    
 SET  @intJobID    = xxx    
 SET  @intJobRunLogID  = -1    
 SET  @intTestMode   = 1    
 SET  @intAuditMode  = 0    
 SET  @mapDirectionFlag=0  
     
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
  
  
SET @varSPName = 'sp_BATL_TrackChange_Standard'    
    
    
BEGIN TRY    
    
  
  
/*************************************************************************  
 GET JOB PARAMETERS  
*************************************************************************/  
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'RestoreArchiveFromLoadLogID',  
       @vcRegValue OUTPUT  
         
SET  @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)  
  
INSERT INTO @Logs Values ('Get Job Parameters:RestoreArchiveFromLoadLogID:' + CAST(@intArchiveLoadLogID AS VARCHAR))  
    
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
     
    
   /***********************************************************    
      Track Changes    
   ***********************************************************/    
  INSERT INTO @Logs Values ('Track Changes beginning for Table: ' + @varTableName )   
   /*********************************************************    
     Flag the New/Termed/Changed/ChangedTermed Records     
   **********************************************************/    
       
SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)  
  
IF @intArchiveLoadLogID=-1   
 SET @varSQLIns = ''  
ELSE  
 SET @varSQLIns = 'INSERT INTO ' + @varArchiveTableName + ' SELECT * FROM ' + @varHistoryTableName + ' WHERE mapArchiveBeginLogID<=' + CAST(@intArchiveLoadLogID as varchar) + ' AND mapArchiveEndLogID>=' + CAST(@intArchiveLoadLogID as varchar) + ' AND mapD
irectionFlag=' + CAST(@mapDirectionFlag as varchar) + ' AND mapJobId=' + CAST(@intJobID as varchar)  
  
  
  
IF (@intPrintSQLOnly = 1)  
BEGIN  
  PRINT (@varSQLDel)  
  PRINT (@varSQLIns)  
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
      
  INSERT INTO @Logs Values ('sp_BATL_MarkActionFlags Finished')   
  
      
    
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
   SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapDirectionFlag=' + CAST(@mapDirectionFlag as varchar)  
   SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapActionCode=''' + ISNULL(RTRIM(@varTermedFlag),'T') + ''''  
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''  
   IF (@intPrintSQLOnly = 0)    
    BEGIN  
     EXEC (@varUpdateStatement)  
     INSERT INTO @Logs Values ('Update Termination Dates Finished')   
    END  
   ELSE  
    BEGIN  
     PRINT (@varUpdateStatement)  
       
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
     INSERT INTO @Logs Values ('Update Blank Termination Dates')   
    END  
   ELSE  
    BEGIN  
     PRINT (@varUpdateStatement)  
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
    IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement = @varUpdateStatement + ' AND A.mapRecordType=''' + @varmapRecordType + ''''  
  
   IF (@intPrintSQLOnly = 0)    
    BEGIN  
     EXEC (@varUpdateStatement)  
     INSERT INTO @Logs Values ('Exclude New Records Finished')   
    END  
   ELSE  
    BEGIN  
     PRINT (@varUpdateStatement)  
    END  
  
  
  
   END  
     
  
/**********************************************************************************************     
       Exclude New Termed Records -  Termed records are any records which have a Term Date <=Today's Date  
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
     INSERT INTO @Logs Values ('Exclude New Termed Records Finished')   
    END  
   ELSE  
    BEGIN  
     PRINT (@varUpdateStatement)  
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
     INSERT INTO @Logs Values ('Exclude Future Terms Finished')   
    END  
   ELSE  
    BEGIN  
     PRINT (@varUpdateStatement)  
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
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapDirectionFlag=B.mapDirectionFlag'  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=B.mapRecordType'  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' INNER JOIN MapFileLoadLog AS C '  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' ON C.MapFileLoadLogId >= B.mapArchiveBeginLogId'  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.MapFileLoadLogId <= B.mapArchiveEndLogId'  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND C.mapJobsId <= B.mapJobId'  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' WHERE A.mapDirectionFlag=' + CAST(@mapDirectionFlag AS VARCHAR)  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapActionCode=''' + ISNULL(RTRIM(@varTermedFlag),'T') + ''''  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapJobId=' +  CAST(@intJobId AS VARCHAR)  
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varUpdateStatement1 = @varUpdateStatement1 + ' AND A.mapRecordType=''' + @varmapRecordType + ''''  
   SET @varUpdateStatement1 = @varUpdateStatement1 + ' GROUP BY A.MapRecordID HAVING COUNT(MapFileLoadLogId) >=' + CAST(ISNULL(@iIncludeNDaysTermed,'0') as varchar)  
  
  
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
   PRINT (@varUpdateStatement1 + ' ' + @varUpdateStatement2 )  
    
  END  
  
 END  
  
    
END TRY    
    
BEGIN CATCH    
  
 IF @@TRANCOUNT >0 ROLLBACK TRANSACTION  
  
       --Get the SP name    
   SELECT @varSPName = object_name(@@procid)    
    
   -- Store the Error Message in the var    
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)    
       
   --This will Raise the Error with the SP Name :: Error Message Set Above    
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
       
   /*************************************************************************    
    Log Error and Conclude Job Logging to mapDataProcessorMonitor    
   *************************************************************************/    
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0    
       
       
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
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName,  @varLogMsg, 1  
   END  
  
   
   
END  
  
  

go
dba.stagetodbo
go
