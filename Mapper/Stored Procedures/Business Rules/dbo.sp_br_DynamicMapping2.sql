CREATE PROCEDURE stage.sp_br_DynamicMapping2  
        (  
        @intEmployersID  int,   
        @intJobsID   int,  
        @intFileLoadLogID int,  
        @intProcessGroupID int,  
        @intPrintSQLOnly int = 0  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will   
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Christopher Richards  $Date  
  
History: Thuy Bui     06/21/2004 Modified  
             Added FAST_FORWARD to cursor creation  
   Richard W Collins   11/22/2004 Modified  
             Added option to print SQL Statements instead of executing them as an optional parameter  
   Richard W Collins   05/15/2008 Modified  TD#3001 (BAEDI) and ITG #80144  
             Added @intpbEmployerID variable   
             Added EmployerOverride check to @intpbEmployerID variable  
	Scott Powell		11/15/2016  Modified size to MAX for QC 206665, 206666, 206667 due to increased
	         sizes of from, where and special field data.
Notes:    
  
Sample:  
  
DECLARE @varValue varchar(255)  
  
exec  sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT  
  
SELECT @varValue  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @intDMTableID int  
  
DECLARE @varInsertFieldName   varchar(255)  
DECLARE @intColumnOrder    int  
DECLARE @intDMTypeID    int  
DECLARE @varSelectTableAlias  varchar(255)  
DECLARE @varSelectFieldName   varchar(255)  
DECLARE @varSelectConstant   varchar(255)  
DECLARE @varSelectSpecialFieldData varchar(MAX)  
  
DECLARE @varSQL      varchar(MAX)  
DECLARE @varInsert     varchar(MAX)  
DECLARE @varSelect     varchar(MAX)  
DECLARE @varFrom     varchar(MAX)  
DECLARE @varWhere     varchar(MAX)  
DECLARE @intInsertFieldFlag   int  
  
DECLARE @varTableName    varchar(255)  
DECLARE @intFromClause    int  
DECLARE @intWhereClause    int  
DECLARE @intDMTableClauseJobID  int  
  
DECLARE @numIsaRecordID    numeric  
DECLARE @numGsRecordID    numeric  
DECLARE @numStRecordID    numeric  
  
DECLARE @varWhereClause1   varchar(255)  
DECLARE @varWhereClause2   varchar(255)  
DECLARE @varFromClause1    varchar(255)  
DECLARE @varFromClause2    varchar(255)  
  
DECLARE @intSTCount     int  
  
/**********************  
 TD #3001  
 Retrieve Employer Override Variable  
***********************/  
DECLARE @varEmployerOverride  varchar(255)  
  
SET @varEmployerOverride = ''  
  
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'EmployerOverride', @varEmployerOverride OUTPUT  
  
SET @varEmployerOverride = ISNULL(@varEmployerOverride,'')  
  
/**********************  
Get the Where clause stuff  
***********************/  
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varWhereClause1', @varWhereClause1 OUTPUT  
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varWhereClause2', @varWhereClause2 OUTPUT  
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varFromClause1', @varFromClause1 OUTPUT  
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varFromClause2', @varFromClause2 OUTPUT  
  
IF @varWhereClause1 IS NULL  
 SET @varWhereClause1 = ''  
IF @varWhereClause2 IS NULL  
 SET @varWhereClause2 = ''  
IF @varFromClause1 IS NULL  
 SET @varFromClause1 = ''  
IF @varFromClause2 IS NULL  
 SET @varFromClause2 = ''  
  
/***********************************  
Get the Cursor for all the Mappings that we will have to do  
***********************************/  
DECLARE csrDM CURSOR FAST_FORWARD FOR  
SELECT mapDMTableID  
FROM    mapJobsDMTable      
WHERE   mapJobsID = @intJobsID  
AND  ProcessGroupID = @intProcessGroupID  
ORDER BY   
  ProcessOrder  
  
  
SET NOCOUNT ON  
OPEN csrDM  
FETCH NEXT FROM csrDM INTO @intDMTableID  

WHILE (@@fetch_status <> -1)  
BEGIN  
  
    IF (@@FETCH_STATUS <> -2)  
  
    BEGIN  
     /*** Get the TableName to see if it an 834 Table ***/  
  SELECT @varTableName = T.TableName  
  FROM mapTables T  
    INNER JOIN mapDMTable DMT ON T.mapTablesID = DMT.mapTablesID  
  WHERE DMT.mapDMTableID = @intDMTableID  
      
  /*** See if the Table is an 834 Table ***/  
  IF PATINDEX('DataOut834%', @varTableName) > 0  
   BEGIN  
    /* Get the ISA Record */  
    SELECT TOP 1 @numIsaRecordID = RecordID  
    FROM DataOut834ISA  
    WHERE mapJobsID = @intJobsID  
    ORDER BY   
      RecordID DESC  
      
    /* Get the GS Record */  
    SELECT TOP 1 @numGsRecordID = RecordID  
    FROM DataOut834GS  
    WHERE mapJobsID = @intJobsID  
    ORDER BY   
      RecordID DESC  
  
    /* Get the ST Record */  
    SELECT TOP 1 @numStRecordID = RecordID  
    FROM DataOut834ST  
    WHERE mapJobsID = @intJobsID  
    ORDER BY   
      RecordID DESC  
   END  
      
     /******************************************  
     Build the Insert for one of the DM Tables  
     ******************************************/  
     DECLARE CsrFields CURSOR FAST_FORWARD FOR  
  SELECT InsertFieldName,  
    ColumnOrder,  
    mapDMMapTypeID,  
    SelectTableAlias,  
    SelectFieldName,  
    SelectConstant,  
    SelectSpecialFieldData  
  FROM    mapDMField      
  WHERE   mapJobsID = -2  
  AND  mapDMTableID = @intDMTableID  
  AND  InsertFieldName NOT IN   
    (  
    SELECT InsertFieldName  
    FROM mapDMField  
    WHERE mapJobsID = @intJobsID  
    AND  mapDMTableID = @intDMTableID  
    )  
  UNION  
  SELECT InsertFieldName,  
    ColumnOrder,  
    mapDMMapTypeID,  
    SelectTableAlias,  
    SelectFieldName,  
    SelectConstant,  
    SelectSpecialFieldData  
  FROM    mapDMField      
  WHERE   mapJobsID = @intJobsID  
  AND  mapDMTableID = @intDMTableID  
  ORDER BY  
    ColumnOrder  
    
  /*********************  
  Clear the working vars  
  *********************/  
  SET @varInsert = ''  
  SET @varSelect = ''  
  SET @varFrom = ''  
  SET @varWhere = ''  
  SET @varSql = ''  
   
  SET NOCOUNT ON  
  OPEN CsrFields  
  FETCH NEXT FROM CsrFields INTO @varInsertFieldName, @intColumnOrder, @intDMTypeID,   
          @varSelectTableAlias, @varSelectFieldName,   
          @varSelectConstant, @varSelectSpecialFieldData  
  WHILE (@@fetch_status <> -1)  
  BEGIN  
    
      IF (@@FETCH_STATUS <> -2)  
    
      BEGIN  
         
       SET @intInsertFieldFlag = 1  
       --SET @varInsert = @varInsert + '[' + @varInsertFieldName + '], '  
         
       IF @intDMTypeID = 1  
        SET @varSelect = @varSelect + '[' + @varSelectTableAlias + '].[' + @varSelectFieldName + '], '  
       IF @intDMTypeID = 2  
        IF (@varInsertFieldName = 'IsaRecordID')  
         BEGIN  
          IF (@varTableName != 'DataOut834ISA')  
           SET @varSelect = @varSelect + CAST(@numIsaRecordID as varchar) + ', '   
         END  
        ELSE IF (@varInsertFieldName = 'GsRecordID')  
         BEGIN  
          IF (@varTableName != 'DataOut834GS')  
           SET @varSelect = @varSelect + CAST(@numGsRecordID as varchar) + ', '   
         END  
        ELSE IF (@varInsertFieldName = 'StRecordID')  
         BEGIN  
          IF (@varTableName != 'DataOut834ST')  
           SET @varSelect = @varSelect + CAST(@numStRecordID as varchar) + ', '   
         END  
        ELSE  
         BEGIN  
          --SET @varSelect = @varSelect + 'NULL, '   
          SET @intInsertFieldFlag = 0  
         END  
       IF @intDMTypeID = 3  
        SET @varSelect = @varSelect + @varSelectConstant + ', '  
       IF @intDMTypeID = 4  
        BEGIN  
         SET @varSelect = @varSelect + @varSelectSpecialFieldData + ', '  
        END  
         
       IF @intInsertFieldFlag = 1  
        BEGIN  
         SET @varInsert = @varInsert + '[' + @varInsertFieldName + '], '  
         
      SET @varInsert = @varInsert + CHAR(13) + CHAR(10) + CHAR(9)  
      SET @varSelect = @varSelect + CHAR(13) + CHAR(10) + CHAR(9)  
     END    
      END  
  
   FETCH NEXT FROM CsrFields INTO @varInsertFieldName, @intColumnOrder, @intDMTypeID,   
           @varSelectTableAlias, @varSelectFieldName,   
           @varSelectConstant, @varSelectSpecialFieldData  
  END  
  CLOSE CsrFields  
  DEALLOCATE CsrFields  
      
     /************************  
     Fix the Insert / Select Statement  
     ************************/  
     IF (LEN(@varSelect) > 0)  
      BEGIN  
         
       /**** Get the Table ***/  
       /*  
       SELECT @varTableName = T.TableName  
       FROM mapTables T  
      INNER JOIN mapDMTable DMT ON T.mapTablesID = DMT.mapTablesID  
    WHERE DMT.mapDMTableID = @intDMTableID  
    */  
      
    /*** Get the From and Where Clause ***/  
    IF EXISTS (SELECT mapJobsID  
       FROM mapDMTableClause  
       WHERE mapJobsID = @intJobsID  
       AND  mapDMTableID = @intDMTableID)  
     SET @intDMTableClauseJobID = @intJobsID  
    ELSE   
     SET @intDMTableClauseJobID = -1  
      
  
    SELECT @intFromClause = mapDMFromClauseID,  
      @intWhereClause = mapDMWhereClauseID  
    FROM mapDMTableClause  
    WHERE mapJobsID = @intDMTableClauseJobID  
    AND  mapDMTableID = @intDMTableID  
     
    SELECT @varFrom = FromWhereClause  
    FROM mapDMClause  
    WHERE mapDMClauseID = @intFromClause  
      
    SELECT @varWhere = FromWhereClause  
    FROM mapDMClause  
    WHERE mapDMClauseID = @intWhereClause  
      
    /** Do the find / replace for the FROM And WHERE Clause's **/  
    SET @varWhere = REPLACE(@varWhere, '@varWhereClause1', @varWhereClause1)  
    SET @varWhere = REPLACE(@varWhere, '@varWhereClause2', @varWhereClause2)  
    SET @varFrom = REPLACE(@varFrom, '@varFromClause1', @varFromClause1)  
    SET @varFrom = REPLACE(@varFrom, '@varFromClause2', @varFromClause2)  
  
        
       SET @varInsert = SUBSTRING(@varInsert,1,LEN(@varInsert) - 5) + CHAR(13) + CHAR(10)  
       SET @varInsert = 'INSERT INTO ' + @varTableName   
            + CHAR(13) + CHAR(10) + CHAR(9) + ' (' + @varInsert + ')'  
         
       SET @varSelect = SUBSTRING(@varSelect,1,LEN(@varSelect) - 5) + CHAR(13) + CHAR(10)  
       SET @varSelect = '(SELECT DISTINCT '   
            + CHAR(13) + CHAR(10) + CHAR(9) + @varSelect  
         
         
       /******************************  
        Set the Whole Statement  
       *******************************/  
       SET @varSql = @varInsert + ' ' + @varSelect + ' ' + @varFrom + ' ' + @varWhere + ')'  
         
       SET @varSql = @varInsert + @varSelect + @varFrom + CHAR(13) + CHAR(10) + @varWhere + ')'  
       SET @varSQL = REPLACE(@varSQL,'@intEmployersID',@intEmployersID)  
       SET @varSQL = REPLACE(@varSQL,'@intJobsID',@intJobsID)  
       SET @varSQL = REPLACE(@varSQL,'@intFileLoadLogID',@intFileLoadLogID)  
         
       -- TD #3001  
       -- Set @intpbEmployerID = Override if specified, otherwise mapEmployersID  
       IF(@varEmployerOverride != '')  
       BEGIN  
        SET @varSQL = REPLACE(@varSQL,'@intpbEmployerID',@varEmployerOverride)  
       END  
       ELSE  
       BEGIN  
        SET @varSQL = REPLACE(@varSQL,'@intpbEmployerID',@intEmployersID)  
       END  
         
    /*  
       SET @varInsert = REPLACE(@varInsert,'@intEmployersID',@intEmployersID)  
       SET @varInsert = REPLACE(@varInsert,'@intJobsID',@intJobsID)  
       SET @varInsert = REPLACE(@varInsert,'@intFileLoadLogID',@intFileLoadLogID)  
       SET @varSelect = REPLACE(@varSelect,'@intEmployersID',@intEmployersID)  
       SET @varSelect = REPLACE(@varSelect,'@intJobsID',@intJobsID)  
       SET @varSelect = REPLACE(@varSelect,'@intFileLoadLogID',@intFileLoadLogID)  
       SET @varFrom = REPLACE(@varFrom,'@intEmployersID',@intEmployersID)  
       SET @varFrom = REPLACE(@varFrom,'@intJobsID',@intJobsID)  
       SET @varFrom = REPLACE(@varFrom,'@intFileLoadLogID',@intFileLoadLogID)  
       SET @varWhere = REPLACE(@varWhere,'@intEmployersID',@intEmployersID)  
       SET @varWhere = REPLACE(@varWhere,'@intJobsID',@intJobsID)  
       SET @varWhere = REPLACE(@varWhere,'@intFileLoadLogID',@intFileLoadLogID)  
         
       select len(@varInsert), len(@varSelect), len(@varFrom), len(@varWhere)  
       print @varInsert  
       print @varSelect  
       print @varFrom  
       print @varWhere  
         
       --Print @varInsert + @varSelect + @varFrom + CHAR(13) + CHAR(10) + @varWhere + ')'  
       exec (@varInsert + @varSelect + @varFrom + CHAR(13) + CHAR(10) + @varWhere + ')')  
       */  
   IF (@intPrintSQLOnly = 1)  
           BEGIN  
         Print @varSQL  
    END  
   ELSE  
           BEGIN  
         EXEC (@varSQL)  
    END  
  
  
        
        
      END  
  
    END  
    FETCH NEXT FROM csrDM INTO @intDMTableID  
      
END  
CLOSE csrDM  
DEALLOCATE csrDM  
  
   
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  
  GOTO ERRORHANDLER  
 END  
  
RETURN  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'  
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
