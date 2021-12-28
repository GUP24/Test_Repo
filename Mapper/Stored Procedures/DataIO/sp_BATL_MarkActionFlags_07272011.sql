CREATE PROCEDURE [dbo].[sp_BATL_MarkActionFlags_07272011]  
  (   
   @mapEmployersId    int,  
   @mapJobsId      int,  
   @mapDirectionFlag   smallint,  
   @intmapTableId    int,   
   @intFileFormatID   int,  
   @varmapRecordType   varchar(10),    
   @varTableName     varchar(100),   
   @varArchiveTableName  varchar(100),   
   @varNewFlag     char(5),   
   @varChangedFlag    char(5),    
   @varTermedFlag    char(5),  
   @varTermedChangedFlag  char(5),  
   @bAddBackTerm    bit,  
   @bAddBackTermChange   bit,  
   @varJoinClause    varchar(300),   
   @intPrintSQLOnly   int=0   
  
  )    
/******************************************************************  
Purpose :   This will:  
   Mark the Records in the Table as 'N' for the new ones.  
   Mark the Records in the Table as 'C' for the changed ones  
   Mark the Records in the Table as 'T' for the termed ones  
   Mark the Records in the Table as 'TC' for the termed ones because of change  
     
Inputs  :   EmployersId          @mapEmployersId   
   JobID           @mapJobsId   
   Direction Flag         @mapDirectionFlag  
   Map Table Id         @intmapTableId    
   File Format Id         @intFileFormatID   
   map Record Type Value       @varmapRecordType   
   DataIO Table Name        @varTableName      
   DataIO Archive Table Name      @varArchiveTableName  
   Flag to use to identify New Records    @varNewFlag  
   Flag to use to identify Changed Records   @varChangedFlag  
   Flag to use to identify Termed Records   @varTermedFlag  
   Flag to use to identify Termed Changed Records @varTermedChangedFlag  
   Add Back Term         @bAddBackTerm    
   Add Back Term Change       @bAddBackTermChange    
   Join Clause          @varJoinClause  
   Print Dynamic SQL do not execute    @intPrintSQLOnly   
       
Returns :   None  
  
Authors : Gaye Finn  10/06/2010    
  
History: Gaye Finn  01/06/2011  
    -Bug Fix - Change mapLoadLogId when adding back terms  
    -Bug Fix - Change replace when adding back term changes  
              
Example: EXEC stage.sp_BATL_MarkActionFlags   @mapEmployersID=7001,   
              @mapJobsId=1450,   
              @mapDirectionFlag=0,  
              @intmapTableId=1504,   
              @intFileFormatID=1516,  
              @varmapRecordType='IB',  
              @varTableName = 'DataIOGeneric',    
              @varArchiveTableName='ArchiveDataIOGeneric',  
              @varNewFlag='A' ,  
              @varChangedFlag='C',  
              @varTermedFlag='D',  
              @varTermedChangedFlag='TC',  
              @bAddBackTerm=1,    
              @bAddBackTermChange=1,    
              @varJoinClause='A.KeyField1=B.KeyField1 and A.KeyField2 = B.KeyField2',  
              @intPrintSQLOnly=1   
*******************************************************************/  
AS  
  
SET NOCOUNT ON  
  
  
DECLARE @intLogLoadID    int  
DECLARE @intError     int  
DECLARE @varMessage     varchar(255)  
DECLARE @varSPName     varchar(50)  
DECLARE @varStoredProc    varchar(200)  
DECLARE @varLogMsg     varchar(200)  
  
  
DECLARE @iLogRowCount  int  
DECLARE @iLogRowIncrement int  
  
  
DECLARE @varUpdateStatement   varchar(8000)  
DECLARE @varSelectStatement   varchar(8000)  
DECLARE @varTermStatement   varchar(8000)  
DECLARE @varTermChangeStatement  varchar(8000)  
DECLARE @varJoinFields    varchar(8000)  
DECLARE @varFieldList    varchar(8000)  
DECLARE @varFieldChangeList   varchar(8000)  
  
  
BEGIN  
  
  
/*  
DECLARE @mapEmployersId    int,  
  @mapJobsId      int,  
  @mapDirectionFlag   smallint,  
  @intmapTableId    int,   
  @intFileFormatID   int,  
  @varmapRecordType   varchar(10),  
  @varTableName     varchar(100),   
  @varArchiveTableName  varchar(100),   
  @varNewFlag     char(5),  
  @varChangedFlag    char(5),  
  @varTermedFlag    char(5),  
  @varTermEdChangedFlag  char(5),  
  @bAddBackTerm    bit,  
  @bAddBackTermChange   bit,  
  @varJoinClause    varchar(500),   
  @intPrintSQLOnly   int   
  
SELECT @mapEmployersId = 22023  
  ,@mapJobsId   =1467  
  ,@mapDirectionFlag=0  
  ,@intmapTableId=1504   
  ,@intFileFormatID= 1531  
  ,@varmapRecordType='D'  
  ,@varTableName = 'DataIOGeneric'    
  ,@varArchiveTableName='ArchiveDataIOGeneric'  
  ,@varNewFlag='N'  
  ,@varChangedFlag='C'  
  ,@varTermedFlag='T'  
  ,@varTermedChangedFlag='TC'  
  ,@bAddBackTerm=1    
  ,@bAddBackTermChange=1    
  ,@varJoinClause='A.KeyField1=B.KeyField1'  
  ,@intPrintSQLOnly=1   
*/    
  
BEGIN TRY  
  
SET @varStoredProc = 'sp_BATL_MarkActionFlags'  
  
--Create a table variable to hold log messages  
DECLARE @Logs TABLE (ID int IDENTITY(1,1), Msg VARCHAR(200))  
  
/*************************************************************************  
 Get current Load Log ID for this job  
*************************************************************************/  
EXEC sp_dp_GetCurrentLoadLogID @mapJobsId, @intLogLoadID OUTPUT  
INSERT INTO @Logs Values ('Get Load Log ID')  
  
 IF @varArchiveTableName IS NOT NULL AND EXISTS(select sc.* from sys.objects so inner join sys.columns sc on so.object_ID = sc.object_ID where so.type = 'u'  
     and so.name = @varArchiveTableName)  
  BEGIN  
  
  
  CREATE TABLE #AllRecords   
  (  
  DataIORecordID bigint,  
  ArchiveDataIORecordID bigint,  
  Match bit  
  )  
   --Determine Join Clause  
   SET @varJoinFields=  @varJoinClause  
   SET @varJoinFields = @varJoinFields + ' AND A.[mapDirectionFlag] = B.[mapDirectionFlag]'   
   SET @varJoinFields = @varJoinFields + ' AND A.[mapJobId] = B.[mapJobId]'  
   
  
   --Determine Full Field List to extract from Archive table for 'T'/'TC' Records  
   SELECT @varFieldList = COALESCE(@varFieldList + ', ', '') +  [Name] FROM  sys.columns  WHERE [object_id] = object_id(N'[dbo].[' + @varTableName + ']') AND Is_Identity=0 ORDER BY [column_id]  
  
   --Determine Fields to Track   
   SELECT @varFieldChangeList = COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(A.' + [FieldName] + ','''')=ISNULL(B.' + [FieldName] + ','''')' FROM mapFieldFormats MFF WHERE  [CompareChanges] = 1 AND  [mapTablesID] = @intmapTableId and mapfileformatsid=@intFileFormatID  
  
   --Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table  
   SET @varSelectStatement = 'INSERT INTO #AllRecords '  
   SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'  
   SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B'  
   SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields  
   SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)  
   SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@mapDirectionFlag AS VARCHAR) + ')=' + CAST(@mapDirectionFlag AS VARCHAR)  
   SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@mapJobsId AS VARCHAR) + ') =' + CAST(@mapJobsId AS VARCHAR)   
   SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@mapJobsId AS VARCHAR) + ') =' + CAST(@mapJobsId AS VARCHAR)   
   IF (ISNULL(@varmapRecordType,'') <> '') SET @varSelectStatement = @varSelectStatement + ' AND (A.mapRecordType=''' + @varmapRecordType + ''' OR B.mapRecordType=''' +  @varmapRecordType + ''')'  
   INSERT INTO @Logs Values ('DataIO and Archive Tables Full Outer Join Statement Generation')  
  
  
   --Mark all New Records --  
   --Mark all Changed Records ---  
  
   SET @varUpdateStatement = 'UPDATE A SET mapActionCode= '   
   SET @varUpdateStatement = @varUpdateStatement + ' CASE WHEN ArchiveDataIORecordId IS NULL THEN ''' + ISNULL(RTRIM(@varNewFlag),'N') + ''' WHEN ArchiveDataIORecordId IS NOT NULL AND Match=0 THEN ''' + ISNULL(RTRIM(@varChangedFlag),'N') +  ''' ELSE NULL'
   
   SET @varUpdateStatement = @varUpdateStatement + ' END FROM ' + @varTableName + ' AS A '  
   SET @varUpdateStatement = @varUpdateStatement + ' INNER JOIN #AllRecords AS B ON A.mapRecordId = B.DataIORecordId '  
   SET @varUpdateStatement = @varUpdateStatement + ' WHERE A.[mapErrorCode] IS NULL '  
     
   INSERT INTO @Logs Values ('New and Changed Record Statement Generation')  
       
   SET @varFieldList = REPLACE(@varFieldList,'mapErrorCode','NULL')  
   SET @varFieldList = REPLACE(@varFieldList,'mapActionCode','''' + ISNULL(RTRIM(@varTermedFlag) + '''','T'))   
   SET @varFieldList = REPLACE(@varFieldList,'mapJobRunLogID',CAST(@intLogLoadID AS Varchar))  
  
  
   --Add Back Termed Records from Archive Table--  
  
   IF (@bAddBackTerm=1)   
   BEGIN  
  
    SET @varTermStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList+  ' FROM ' + @varArchiveTableName + ' AS A INNER JOIN #AllRecords AS B ON A.mapRecordId = B.ArchiveDataIORecordId WHERE B.DataIORecordId IS NULL'  
       
    INSERT INTO @Logs Values ('Add Back Termed Records Statement Generation')  
      
  
   END  
  
  
   --Add Back Termed Changed Records from Archive Table --   
  
   IF (@bAddBackTermChange=1)   
   BEGIN  
  
    SET @varFieldList = REPLACE(@varFieldList,ISNULL('''' + RTRIM(@varTermedFlag) + ''',','''T'','),ISNULL('''' + RTRIM(@varTermedChangedFlag) + ''',','''TC'','))   
  
    SET @varTermChangeStatement = 'INSERT INTO ' + @varTableName + ' SELECT ' + @varFieldList+  ' FROM ' + @varArchiveTableName + ' AS A INNER JOIN #AllRecords AS B ON A.mapRecordId = B.ArchiveDataIORecordId WHERE B.DataIORecordId IS NOT NULL AND Match=0'
  
  
    INSERT INTO @Logs Values ('Add Back Term Changed Record Statement Generation')  
     
  
   END  
  
  
  IF (@intPrintSQLOnly = 0)   
   BEGIN  
     EXEC (@varSelectStatement)   
     EXEC (@varUpdateStatement)   
     INSERT INTO @Logs Values ('Marked New And Changed Records for:' + @varTableName)  
     EXEC (@varTermStatement)  
     INSERT INTO @Logs Values ('Added Termed Records to Table:' + @varTableName )  
     EXEC (@varTermChangeStatement)   
     INSERT INTO @Logs Values ('Added Termed Changed Records to Table:' + @varTableName )  
   END  
  ELSE    
   BEGIN  
    PRINT ('CREATE TABLE #AllRecords (DataIORecordID bigint,ArchiveDataIORecordID bigint,Match bit)')  
    PRINT (@varSelectStatement)    
    PRINT (@varUpdateStatement)  
    PRINT (@varTermStatement)  
    PRINT (@varTermChangeStatement)  
   END  
  
 END  
  
  
  
END TRY  
   BEGIN CATCH  
  
     
  
      --Get the SP name  
   SELECT @varSPName = object_name(@@procid)  
  
   -- Store the Error Message in the var  
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  
     
   --This will Raise the Error with the SP Name :: Error Message Set Above  
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
     
   /*************************************************************************  
    Log Error and Conclude Job Logging to mapDataProcessorMonitor  
   *************************************************************************/  
   EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0  
     
     
   RAISERROR(@varMessage, 16, 1)  
  
   END CATCH;  
  
  
  
SET @iLogRowCount =(SELECT COUNT(*) FROM @Logs)  
SET @iLogRowIncrement=0  
  
--Loop Through all the Log Messages and insert into database  
WHILE (@iLogRowIncrement < @iLogRowCount)  
  BEGIN  
   SET @iLogRowIncrement = @iLogRowIncrement + 1  
   SET @varLogMsg = (SELECT Msg FROM @Logs WHERE Id=@iLogRowIncrement)  
   EXEC sp_dp_LogDataProcessorState @mapJobsID, @intLogLoadID, 0, @varStoredProc,  @varLogMsg, 1  
  END  
  
  
  
  
  
END  
RETURN  
  


go
dba.stagetodbo
go
