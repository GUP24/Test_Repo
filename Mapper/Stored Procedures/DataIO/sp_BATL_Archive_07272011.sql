CREATE PROCEDURE [dbo].[sp_BATL_Archive_07272011]              
      (              
       @intClientID     int,              
       @intJobID      int,              
       @intSystemID    int,              
       @intDirectionFlag   int,              
       @intPrintSQLOnly    int = 0              
      )              
              
AS              
              
              
/******************************************************************              
Purpose : This procedure will archive the DataIO tables              
    (including Client, Member, but not ESO and 834 tables)              
              
Inputs  :   mapClientID              
   mapJobID              
   mapSystemID              
   mapDirectionFlag              
                
Returns :   None              
              
Authors : G FINN    12/21/2010            
History : Jeremy Gannaway  12/29/2010              
    - Added DataIOxxx Tables for TCS Outbound feeds              
    - Added logic when defining @varFieldChangeList                 
   G FINN    01/04/2011              
    - Added additional Logging              
    - Removed unnecessary Joins              
    - Added additional Print Statement              
   G Finn    01/27/2011              
    - Changes KeyField for MemberCoverage table              
   Jeremy Gannaway  02/09/2011            
    - Added DataIOPolicyDivision            
   G Finn             
    - Changed DataIOGeneric table name to use like operator to allow for multiple tables with a similar name            
   Bobby Viall   03/17/2011            
    - Excluded DataIOESO table from this procedure      
 G Finn             
    - Temporary Fix to exclude Logs from Transaction and Updated DataIOSalary Keys  
Notes :              
              
*******************************************************************/              
              
DECLARE @intError    int              
DECLARE @varMessage    varchar(2000)              
DECLARE @varSPName    varchar(100)              
              
DECLARE @varLogMsg    varchar(500)              
DECLARE @vcRegValue    varchar(255)              
DECLARE @intJobRunLogID   int              
              
DECLARE @intTestMode   int              
              
              
DECLARE @varTableId    int              
DECLARE @varTableName   varchar(100)              
DECLARE @varArchiveTableName varchar(100)              
DECLARE @varHistoryTableName varchar(100)              
DECLARE @varTermedChangedFlag char(5)              
DECLARE @recordCount   int              
DECLARE @recordPosition   int              
DECLARE @recordColumnCount  int              
DECLARE @recordColumnPosition int              
DECLARE @recordIDCount   int              
DECLARE @recordIDPosition  int              
DECLARE @varIDField    varchar(100)              
DECLARE @varField    varchar(100)              
DECLARE @intxType    int              
DECLARE @varSQLInsUpd   varchar(4000)              
DECLARE @varSQLSelect   varchar(4000)              
DECLARE @varSQLFrom    varchar(4000)              
DECLARE @varSQLWhere   varchar(8000)              
DECLARE @varSQL     varchar(8000)              
DECLARE @varSQLDel VARCHAR(800)              
DECLARE @varSQLIns VARCHAR(8000)              
DECLARE @varJoinFields VARCHAR(1000)              
DECLARE @varSelectStatement VARCHAR(8000)              
DECLARE @varFieldChangeList VARCHAR(8000)              
              
SET  @varSPName = 'sp_BATL_Archive'              
              
SET  @varLogMsg = 'Beginning sp_BATL_Archive'              
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR              
              
              
BEGIN TRY              
              
SET  @varLogMsg = 'Get CurrentJobRunLogID'              
              
EXEC sp_mapGetDBRegValue @intClientID,               
       @intJobID,         
       'CurrentJobRunLogID',              
       @vcRegValue OUTPUT              
                     
SET  @intJobRunLogID = @vcRegValue              
              
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR              
              
SET  @varLogMsg = 'Get TestMode flag'              
              
SELECT @intTestMode = TestMode              
FROM mapJobsPrefs               
WHERE mapJobsID  = @intJobID              
              
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR              
              
              
IF @intTestMode = 0              
 BEGIN              
  -- Get the List of tables to Archive              
  SET @varLogMsg = 'Temp table: all DataIO tables'              
                
  CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableId INT, TableName varchar(100), ArchiveTableName varchar(100), HistoryTableName varchar(100),TermedChangedFlag char(5))              
             
  INSERT INTO #tmpTables (TableId,TableName, ArchiveTableName, HistoryTableName,TermedChangedFlag)              
   SELECT DISTINCT              
    mt.mapTablesId,mt.TableName,mt.ArchiveTableName,mt.HistoryTableName ,mjtc.TermedChangedFlag              
   FROM               
    mapTables mt              
   LEFT JOIN               
    mapJobsTrackChanges mjtc               
   ON              
    mt.mapTablesId = mjtc.mapTablesID AND mjtc.mapJobsId=@intJobID              
   WHERE               
    TableName LIKE 'DATAIO%' AND  TableName NOT LIKE 'DataIO834%' AND  TableName NOT LIKE 'DataIOESO%'              
                  
   ORDER BY               
    TableName              
              
  SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables               
              
  IF (@intPrintSQLOnly = 0) BEGIN TRANSACTION              
                
              
  -- Loop through all the tables               
  WHILE (@recordPosition <= @recordCount)              
   BEGIN              
    -- Get TableNames, ArchiveTableNames, and HistoryTableNames              
    SET @varLogMsg = 'Get TableId,TableName, ArchiveTableName, HistoryTableName, and TermedChangedFlag'              
                  
    SELECT  @varTableId    = TableId,              
      @varTableName   = TableName,               
      @varArchiveTableName = ArchiveTableName,              
      @varHistoryTableName = HistoryTableName,              
      @varTermedChangedFlag = TermedChangedFlag              
    FROM  #tmpTables              
    WHERE  recordPosition   = @recordPosition              
              
              
    IF @varArchiveTableName IS NOT NULL              
     BEGIN              
              
      SET  @varLogMsg = 'Starting Archive for Table:' + @varTableName              
     -- EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR              
              
              
              
      CREATE TABLE #tmpColumns (recordPosition int identity(1,1), Name varchar(100), xType int)              
      CREATE TABLE #tmpIDFields (recordIDPosition int identity(1,1), IDField varchar(100))              
              
      IF @varTableName = 'DataIOClientBenefitClass'    INSERT INTO #tmpIDFields (IDField) SELECT 'mapClientID' UNION ALL SELECT 'BenefitClassID'              
      IF @varTableName = 'DataIOClientBenefitPlan'    INSERT INTO #tmpIDFields (IDField) SELECT 'mapClientID' UNION ALL SELECT 'PlanID'              
      IF @varTableName = 'DataIOClientDepartment'     INSERT INTO #tmpIDFields (IDField) SELECT 'mapClientID' UNION ALL SELECT 'DepartmentID'              
      IF @varTableName = 'DataIOClientDivision'     INSERT INTO #tmpIDFields (IDField) SELECT 'mapClientID' UNION ALL SELECT 'DivisionID'              
      IF @varTableName = 'DataIOClientLocation'     INSERT INTO #tmpIDFields (IDField) SELECT 'mapClientID' UNION ALL SELECT 'LocationID'              
              
      IF @varTableName = 'DataIOBeneficiaryPercentage'   INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ProductCode'              
      IF @varTableName = 'DataIOCoordinationOfBenefit'   INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'COB_ID'              
      IF @varTableName = 'DataIOCoordinationOfBenefitAssignment' INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'COB_ID'              
      IF @varTableName = 'DataIOInfoField'      INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'InfoFieldName'              
      IF @varTableName = 'DataIOMember'       INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID'              
      IF @varTableName = 'DataIOMemberAdditionalInfo'    INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID'              
      IF @varTableName = 'DataIOMemberCoverage'     INSERT INTO #tmpIDFields (IDField) SELECT 'EnrollID'               
      IF @varTableName = 'DataIOOrgField'       INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'OrgFieldName'              
      IF @varTableName = 'DataIOParentDMTableID'     INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID'              
      IF @varTableName = 'DataIOPremiumPayment'     INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ProductCode'              
      IF @varTableName = 'DataIOSalary'       INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'SalaryName' UNION ALL SELECT 'SalaryBeginDate'                   
      IF @varTableName = 'DataIOSalaryIllustration'    INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID'              
                    
      IF @varTableName LIKE 'DataIO834%' INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'mapDMTableID' UNION ALL SELECT 'mapDMTableID' UNION ALL SELECT 'ProductBAFFCode' UNION ALL SELECT 'AdditionalInformation'              
                    
      IF @varTableName = 'DataIOTCSDemo'       INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'              
      IF @varTableName = 'DataIOTCSCoverage'      INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID' UNION ALL SELECT 'Policy'              
      IF @varTableName = 'DataIOTCSDeduction'      INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'              
      IF @varTableName = 'DataIOTCSFMLA1'       INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'              
      IF @varTableName = 'DataIOTCSFMLA2'       INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'              
                    
      IF @varTableName Like 'DataIOGeneric%'       INSERT INTO #tmpIDFields (IDField) SELECT 'KeyField1' UNION ALL SELECT 'KeyField2' UNION ALL SELECT 'KeyField3'              
                    
            
      IF @varTableName = 'DataIOClaim'       INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOClaimantInfo'      INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOClaimPayment'      INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'ClaimPaymentID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOClaimPaymentDetail'    INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'ClaimPaymentID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOClaimPaymentStatus'    INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'ClaimPaymentID' UNION ALL SELECT 'PaymentStatusRecordCreateTimestamp' UNION ALL SELECT 'BeginRowDate'
   
    
      
        
         
             
             
      IF @varTableName = 'DataIOClaimStatus'      INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOComponentPayee'     INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'PaymentTypeCode' UNION ALL SELECT 'ComponentCode' UNION ALL SELECT 'BeginDate'           
UNION ALL SELECT 'SecondaryJurisdictionCode'  UNION ALL SELECT 'PayeeCustomerID' UNION ALL SELECT 'PayeeInternalSequenceID' UNION ALL SELECT 'PayeeRecordCreateTimestamp' UNION ALL SELECT 'AssignorCustomerID'            
UNION ALL SELECT 'AssignorInternalSequenceID'           
UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOIndividualAgreement'    INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOIndividualPlan'     INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'PlanID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOInsuredClaimInfo'     INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOLTDClaimCoverage'     INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'BeginRowDate'              
      IF @varTableName = 'DataIOSTDClaimCoverage'     INSERT INTO #tmpIDFields (IDField) SELECT 'MemberID' UNION ALL SELECT 'ClaimID' UNION ALL SELECT 'BeginRowDate'              
                    
      IF @varTableName = 'DataIOPolicyDivision'     INSERT INTO #tmpIDFields (IDField) SELECT 'PolicyID' UNION ALL SELECT 'DivisionID'             
            
                   
      -- Get field names and their datatypes for the current table              
      INSERT INTO #tmpColumns (Name, xType)              
SELECT c.Name, c.system_type_id              
       FROM sys.columns c              
       INNER JOIN sys.objects o              
        ON c.object_ID = o.object_ID              
       WHERE o.type = 'U'              
        AND o.Name = @varTableName              
        AND c.Name NOT IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapJobRunLogID', 'mapDirectionFlag', 'mapSystemID', 'mapClientID', 'mapErrorCode')              
              
              
              
              
      /**********************************************************************************              
       Update the Archive table with the most Current Data in the Historic Archive Table              
      **********************************************************************************/              
              
SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@intDirectionFlag as varchar)              
SET @varSQLIns = 'INSERT INTO ' + @varArchiveTableName + ' SELECT * FROM ' + @varHistoryTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@intDirectionFlag as varchar) + ' AND mapArchiveIsCurrent=1'            
  
              
              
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
              
              
              
      /**********************************************************************************              
       Create a Temporary Table and join the Current DataSet with the Archive DataSet              
      **********************************************************************************/              
              
CREATE TABLE #AllRecords               
  (              
  CurrentDataIORecordID bigint,              
  ArchiveDataIORecordID bigint,              
  Match bit              
  )              
              
   
 --Determine Join Clause              
 SET @varJoinFields=NULL              
 SELECT @varJoinFields = COALESCE(@varJoinFields + ' AND ', '') +  'ISNULL(A.' + [IDField] + ','''')=ISNULL(B.' + [IDField] + ','''')' FROM #tmpIDFields               
 SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)              
 SET @varJoinFields = @varJoinFields + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)              
 SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)               
 SET @varJoinFields = @varJoinFields + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)               
              
              
 --JG - Added logic when defining @varFieldChangeList              
 SET @varFieldChangeList=NULL               
 SELECT @varFieldChangeList = CASE              
 WHEN xType IN (106) THEN              
  COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(CONVERT(varchar, A.' + [Name] + '),'''')=ISNULL(CONVERT(varchar, B.' + [Name] + '),'''')'           
 ELSE              
  COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(A.' + [Name] + ','''')=ISNULL(B.' + [Name] + ','''')'              
 END              
 FROM #tmpColumns              
              
                
 --Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table              
 SET @varSelectStatement = 'INSERT INTO #AllRecords '              
 SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'              
 SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B'              
 SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields              
 SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)              
 SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)              
 SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)               
 SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)               
              
    IF (@intPrintSQLOnly = 0)               
     BEGIN              
       EXEC (@varSelectStatement)               
     END              
    ELSE                
     BEGIN              
      PRINT ('CREATE TABLE #AllRecords (CurrentDataIORecordID bigint,ArchiveDataIORecordID bigint,Match bit)')              
      PRINT (@varSelectStatement)                
     END              
              
               
                
      /**********************************************************************************              
          Perform the Updates to the History Table              
      **********************************************************************************/              
              
              
DECLARE @varSQLUpdateDeletes VARCHAR(8000)              
DECLARE @varSQLUpdateChanges VARCHAR(8000)              
DECLARE @varSQLUpDateNoChange VARCHAR(8000)              
DECLARE @varSQLInsertNewChanged VARCHAR(8000)              
DECLARE @varSQLSelectNewChanged VARCHAR(8000)              
DECLARE @varFieldSelectList VARCHAR(8000)              
DECLARE @varFieldInsertList VARCHAR(8000)              
              
SET @varSQLUpdateDeletes=NULL              
SET @varSQLUpdateChanges=NULL              
SET @varSQLUpDateNoChange=NULL              
SET @varSQLInsertNewChanged=NULL              
SET @varSQLSelectNewChanged=NULL              
SET @varFieldSelectList=NULL              
SET @varFieldInsertList=NULL              
              
    --Update Deletes              
     SET @varSQLUpdateDeletes = ' UPDATE H  SET  H.mapArchiveEndDate = GetDate(),H.mapArchiveIsDeleted=1,H.mapArchiveIsCurrent=0,H.mapArchiveDeleteLogID= '  + CAST(@intJobRunLogID AS VARCHAR(10))              
           + ' FROM ' + @varHistoryTableName + ' H                
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID              
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NULL'              
              
              
   --Update Changes              
     SET @varSQLUpdateChanges = ' UPDATE H  SET  H.mapArchiveEndDate = GetDate(),H.mapArchiveIsCurrent=0 FROM ' + @varHistoryTableName + ' H                
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID              
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0'              
              
    --Update No Change              
     SET @varSQLUpDateNoChange = ' UPDATE H  SET  H.mapArchiveEndLogID= '  + CAST(@intJobRunLogID AS VARCHAR(10))              
    + ' FROM ' + @varHistoryTableName + ' H                
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID              
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=1'              
              
              
    -- New/Changed Records Inserts              
    SELECT @varFieldInsertList = COALESCE(@varFieldInsertList + ',', '') +  [Name] FROM #tmpColumns               
    SELECT @varFieldSelectList = COALESCE(@varFieldSelectList + ',C.', '') +  [Name] FROM #tmpColumns               
              
              
   SET @varSQLInsertNewChanged = ' INSERT INTO ' + @varHistoryTableName +                
           ' (mapArchiveBeginDate, mapJobID, mapJobRunLogID, mapArchiveBeginLogID,mapArchiveEndLogID,mapArchiveIsCurrent,mapArchiveIsDeleted,mapDirectionFlag, mapSystemID, mapClientID, mapErrorCode, '                
   +  @varFieldInsertList  + ') '              
              
   SET @varSQLSelectNewChanged = '                 
            SELECT GetDate(), C.mapJobID, C.mapJobRunLogID,C.mapJobRunLogID,C.mapJobRunLogID,1,0, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, C.mapErrorCode, '               
   + @varFieldSelectList              
   + ' FROM ' + @varTableName + ' C                
     INNER JOIN #AllRecords A ON C.mapRecordId = A.CurrentDataIORecordID              
     WHERE (A.ArchiveDataIORecordID IS NULL AND A.CurrentDataIORecordID IS NOT NULL) OR               
     (A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0)'              
              
              
              
              
    IF (@intPrintSQLOnly = 0)               
     BEGIN              
      EXEC(@varSQLUpdateDeletes)              
      EXEC (@varSQLUpdateChanges)              
      EXEC (@varSQLUpDateNoChange)              
      EXEC (@varSQLInsertNewChanged + @varSQLSelectNewChanged )              
     END              
    ELSE                
     BEGIN              
      PRINT (@varSQLUpdateDeletes)              
      PRINT (@varSQLUpdateChanges)              
      PRINT (@varSQLUpDateNoChange)              
      PRINT (@varSQLInsertNewChanged + @varSQLSelectNewChanged )              
      PRINT (' DROP TABLE #AllRecords')              
     END              
              
              
   DROP TABLE #tmpColumns              
   DROP TABLE #tmpIDFields              
   DROP TABLE #AllRecords              
              
END              
               
    SET  @recordPosition = @recordPosition + 1              
              
                 
 END              
              
  IF (@@TRANCOUNT>0 AND @intPrintSQLOnly = 0) COMMIT TRANSACTION              
              
  SET  @varLogMsg = 'sp_BATL_Archive completed'              
 -- EXEC sp_dp_LogDataProcessorState  @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR              
 END              
              
              
              
              
ELSE              
 BEGIN              
  SET  @varLogMsg = 'Skip archive due to TestMode'              
 -- EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR              
 END              
              
              
              
END TRY              
   BEGIN CATCH              
              
   IF (@@TRANCOUNT>0 AND @intPrintSQLOnly = 0) ROLLBACK TRANSACTION              
              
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


go
dba.stagetodbo
go
