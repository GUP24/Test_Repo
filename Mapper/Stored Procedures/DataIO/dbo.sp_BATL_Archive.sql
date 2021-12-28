CREATE PROCEDURE [stage].[sp_BATL_Archive]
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

History :

 Jeremy Gannaway    12/29/2010
  - Added DataIOxxx Tables for TCS Outbound feeds
  - Added logic when defining @varFieldChangeList

 G FINN      01/04/2011
  - Added additional Logging
  - Removed unnecessary Joins
  - Added additional Print Statement

 G Finn      01/27/2011
  - Changes KeyField for MemberCoverage table

 Jeremy Gannaway    02/09/2011
  - Added DataIOPolicyDivision

 G Finn
  - Changed DataIOGeneric table name to use like operator to allow for multiple tables with a similar name

 Bobby Viall     03/17/2011
  - Excluded DataIOESO table from this procedure

 G Finn      05/03/2011
  -Fixed Union All Statements to not span multiple lines as this is causing an error

 J Gannaway     05/06/2011
  - Changed varchar's that hold dynamic sql to varchar(MAX)
  - Incorporated the use of sp_PrintVarCharMax to PRINT out the varchar(MAX) variables as
    PRINT truncates varchars at 8000 characters

 J Gannaway     06/02/2011
  - Added DataIOCustomer, DataIOOrgName, DataIOComponentPayeeHst,
    DataIOOverpayment, and DataIOOverpaymentReceipt

 P Killalea     07/21/2011
  - Changed Insert Statement of #AllRecords to exclude records with a mapActionCode of TC

 Gaye Finn     07/22/2011
  - Fix to wrap each single table in a transaction ,Updated DataIOSalary Keys

 Gaye Finn     10/10/2011  QC #127476
  - Add checks for duplicate keys in temp table (QC#  127476)
  - Clear Archive Table once finished

 Gaye Finn     11/03/2011  QC #144803
  - Added DataIOUnumUnclaimedDeathBenefit

 P Killalea     12/13/2011  QC #144782
  - Added logic to use MemberID as a KeyField for jobs using the DataIOeEnroll table

 J Gannaway     02/03/2012  QC #153138
  - Added DataIOCaseCustomizationChange & DataIOPolicyCurrent

  G FINN        02/29/2012 QC# 145841 - Check for duplicates

  G FINN        03/15/2012 Added DataIOTCSRecord8 table ( as per Jeremy)

  Bobby Viall    07/11/2012
  - Added DataIOPayDedDetailAA, DataIOPayDedDetailBB, & DataIOPayDedDetailCC

  Jeremy Gannaway	04/18/2013
  - Added DataIOImportCampera

  Jeremy Gannaway	09/19/2013
  - Added new key field (product) for DataIOTCSCoverage

  Jeremy Gannaway	11/25/2013
  - Added DataIOiMaxCustomVBView

  Seamus Cunningham 03/07/2014 -- See QC-190434
  - Add a check to see if the table has data for the job before trying to archive the table
  - If data is found then archive the table

  Jeremy Gannaway	03/07/2014 -- QC# 190434
  - Added code to get tables from the fn_get_mapTablesToArchive function

  Seamus Cunningham 04/11/2014 -- QC-190434
  - Add a check to see if the history table has data for the job before trying to archive the table
  - If data is found in the history table then archive the table

  Jeremy Gannaway	04/11/2014 -- QC# 190434
  - Added code to not check for records if tables have been explicitely defined in mapJobsTables
  - Added code to log record counts in the mapJobTableCommandLog table
  
  Jeremy Gannaway	10/14/2014	-- QC# 196510
  - Added DataIOiMaxColonialPolicyChange archive keys

  Jeremy Gannaway	06/11/2014	-- QC# 203178
  - Added DataIOCaseCustomizationChangeV2 archive keys

	Larry Huse 4/28/16 - Incident #INC0133019 
		Added indexes for #AllRecords tables.

  Larry Huse	03/17/2017 - QC #207153
  - Added DataIOImportCamperaV2

  Larry Huse	7/7/17 - QC 207493
	Added DataIOeEnrollV2

	Larry Huse 6/11/18 - TASK0253519
		Added DataIOiMaxCategory

	Larry Huse 12/11/18 - Changed comparison logic to use EXCEPT statements for improved performance.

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
DECLARE @varSQLInsUpd   varchar(MAX)
DECLARE @varSQLSelect   varchar(MAX)
DECLARE @varSQLFrom    varchar(MAX)
DECLARE @varSQLWhere   varchar(MAX)
DECLARE @varSQL     varchar(MAX)
DECLARE @varSQLDel VARCHAR(MAX)
DECLARE @varSQLIns VARCHAR(MAX)
DECLARE @varJoinFields VARCHAR(MAX)
DECLARE @varJoinKeyFieldsOnly VARCHAR(MAX)
declare @varJoinFieldsCommas varchar(max)
declare @varJoinFieldsCombo varchar(max)
declare @varJoinFieldsHeader varchar(max)
DECLARE @varSelectStatement VARCHAR(MAX)
DECLARE @varFieldChangeList VARCHAR(MAX)
DECLARE @bitCustomTablesDefined bit = 0
Declare @DuplicatesError Varchar(255)
declare @DuplicateHeaders varchar(max)
declare @DuplicateDetails varchar(max)

DECLARE @dtStart datetime
DECLARE @dtEnd datetime
DECLARE @intRowCount int

SET  @varSPName = object_name(@@procid)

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

  CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableId INT, TableName varchar(100), ArchiveTableName varchar(100), HistoryTableName varchar(100),TermedChangedFlag char(5),CustomTablesDefined bit)

  INSERT INTO #tmpTables (TableId,TableName, ArchiveTableName, HistoryTableName,TermedChangedFlag,CustomTablesDefined)
  SELECT DISTINCT
    mapTablesId, TableName, ArchiveTableName, HistoryTableName, TermedChangedFlag, CustomTablesDefined
   FROM
    fn_get_mapTablesToArchive(@intJobID)

  SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables

  IF EXISTS (SELECT 1 FROM #tmpTables WHERE CustomTablesDefined = 1)
	SET @bitCustomTablesDefined = 1
 --------------------------------------
-- See QC-190434
-- Used to check if table has records
Declare @sSQL NVARCHAR(max)
Declare @HasRecords Int
--------------------------------------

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

    IF (@bitCustomTablesDefined = 0)
    BEGIN
		--------------------------------------
		-- See QC-190434
		-- Find out if table has records
		Set @HasRecords = 0
		SET @sSQL = 'Select @HasRecords = 1 Where Exists (Select mapJobId From ' + @varTableName + ' Where mapJobId = ' +Cast (@intJobID As VarChar) + ')'
		EXEC sp_executesql
		@sSQL,
		N'@HasRecords Int Output',
		@HasRecords Output
		--------------------------------------
	
		--------------------------------------
		-- See QC-190434
		-- Find out if the history table has records
		IF @varHistoryTableName IS NOT NULL And @HasRecords = 0
		BEGIN
		  SET @sSQL = 'Select @HasRecords = 1 Where Exists (Select mapJobId From ' + @varHistoryTableName + ' Where mapJobID = ' +Cast (@intJobID As VarChar) + ')'
		  EXEC sp_executesql
		  @sSQL,
		  N'@HasRecords Int Output',
		  @HasRecords Output
		END
		--------------------------------------
	END
	
	----------------------------------------------
	-- See QC-190434
	-- Include cheek records result in IF Statment
    IF (@varArchiveTableName IS NOT NULL And (@HasRecords = 1 OR @bitCustomTablesDefined = 1))
	----------------------------------------------
		
     BEGIN
	  
      SET  @varLogMsg = 'Starting Archive for Table:' + @varTableName
      IF @intPrintSQLOnly = 1
		  BEGIN
			SET  @varLogMsg = 'Print Archive SQL for Table:' + @varTableName
		  End
      EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

      CREATE TABLE #tmpColumns (recordPosition int identity(1,1), Name varchar(100), xType int)
      CREATE TABLE #tmpIDFields (recordIDPosition int identity(1,1), IDField varchar(100), xType int default 0)


      IF @varTableName = 'DataIOClientBenefitClass'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'mapClientID'
  UNION ALL
  SELECT 'BenefitClassID'
      IF @varTableName = 'DataIOClientBenefitPlan'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'mapClientID'
  UNION ALL
  SELECT 'PlanID'
      IF @varTableName = 'DataIOClientDepartment'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'mapClientID'
  UNION ALL
  SELECT 'DepartmentID'
      IF @varTableName = 'DataIOClientDivision'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'mapClientID'
  UNION ALL
  SELECT 'DivisionID'
      IF @varTableName = 'DataIOClientLocation'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'mapClientID'
  UNION ALL
SELECT 'LocationID'

      IF @varTableName = 'DataIOBeneficiaryPercentage'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ProductCode'
      IF @varTableName = 'DataIOCoordinationOfBenefit'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'COB_ID'
      IF @varTableName = 'DataIOCoordinationOfBenefitAssignment'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'COB_ID'
      IF @varTableName = 'DataIOInfoField'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'InfoFieldName'
      IF @varTableName = 'DataIOMember'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
      IF @varTableName = 'DataIOMemberAdditionalInfo'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
      IF @varTableName = 'DataIOMemberCoverage'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'EnrollID'
      IF @varTableName = 'DataIOOrgField'
  INSERT INTO #tmpIDFields (IDField)                     SELECT 'MemberID'
  UNION ALL
  SELECT 'OrgFieldName'
      IF @varTableName = 'DataIOParentDMTableID'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
      IF @varTableName = 'DataIOPremiumPayment'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ProductCode'
      IF @varTableName = 'DataIOSalary'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'SalaryName'
  UNION ALL
  SELECT 'SalaryBeginDate'
      IF @varTableName = 'DataIOSalaryIllustration'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'

      IF @varTableName LIKE 'DataIO834%'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'mapDMTableID'
  UNION ALL
 SELECT 'mapDMTableID'
  UNION ALL
  SELECT 'ProductBAFFCode'
  UNION ALL
  SELECT 'AdditionalInformation'

      IF @varTableName = 'DataIOTCSDemo'       INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'
      IF @varTableName = 'DataIOTCSCoverage'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'EmployeeID'
  UNION ALL
  SELECT 'Policy'
  UNION ALL
  SELECT 'Product'
      IF @varTableName = 'DataIOTCSDeduction'      INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'
      IF @varTableName = 'DataIOTCSFMLA1'       INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'
      IF @varTableName = 'DataIOTCSFMLA2'       INSERT INTO #tmpIDFields (IDField) SELECT 'EmployeeID'

      IF @varTableName Like 'DataIOGeneric%'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'KeyField1'
  UNION ALL
  SELECT 'KeyField2'
  UNION ALL
  SELECT 'KeyField3'
  UNION ALL  
  SELECT 'mapRecordType'  


      IF @varTableName = 'DataIOClaim'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOClaimantInfo'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOClaimPayment'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'ClaimPaymentID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOClaimPaymentDetail'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'ClaimPaymentID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOClaimPaymentStatus'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'ClaimPaymentID'
  UNION ALL
  SELECT 'PaymentStatusRecordCreateTimestamp'
  UNION ALL
  SELECT 'BeginRowDate'

      IF @varTableName = 'DataIOClaimStatus'

  INSERT INTO #tmpIDFields (IDField)
 SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOComponentPayee'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'PaymentTypeCode'
  UNION ALL
  SELECT 'ComponentCode'
  UNION ALL
  SELECT 'BeginDate'
  UNION ALL
  SELECT 'SecondaryJurisdictionCode'
  UNION ALL
  SELECT 'PayeeCustomerID'
  UNION ALL
  SELECT 'PayeeInternalSequenceID'
  UNION ALL
  SELECT 'PayeeRecordCreateTimestamp'
  UNION ALL
  SELECT 'AssignorCustomerID'
  UNION ALL
  SELECT 'AssignorInternalSequenceID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOIndividualAgreement'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOIndividualPlan'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'PlanID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOInsuredClaimInfo'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOLTDClaimCoverage'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOSTDClaimCoverage'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  UNION ALL
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOPolicyDivision'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'PolicyID'
  UNION ALL
  SELECT 'DivisionID'
      IF @varTableName = 'DataIOComponentPayeeHst'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'PaymentTypeCode'
  UNION ALL
  SELECT 'ComponentCode'
  UNION ALL
  SELECT 'BeginDate'
  UNION ALL
  SELECT 'SecondaryJurisdictionCode'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOCustomer'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'CustomerID'
  UNION ALL
  SELECT 'RowCreateDate'
      IF @varTableName = 'DataIOOrgName'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'CustomerID'
  UNION ALL          SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOOverpayment'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'BeginRowDate'
      IF @varTableName = 'DataIOOverpaymentDetail'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'ClaimID'
  union all
  select 'ComponentCode'
  UNION ALL
  SELECT 'BeginRowDate'
  union all
  select 'Sequence'

      IF @varTableName = 'DataIOOverpaymentReceipt'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'ClaimID'
  UNION ALL
  SELECT 'OverpaymentRecordCreateTimestamp'
  UNION ALL
  SELECT 'BeginRowDate'

  IF @varTableName ='DataIOUnumUnclaimedDeathBenefit'
  INSERT INTO #tmpIDFields (IDField)
  SELECT '[UDBA-ADMIN-SOURCE-KEY-IDENTIFI]'

  IF @varTableName ='DataIOeEnroll'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'

  IF @varTableName ='DataIOeEnrollV2'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  union all
  select 'PolicyNumber'
  union all
  select 'Division'
  union all
  select 'Class'
  union all
  select 'mapErrorCode'

  IF @varTableName ='DataIOeEnrollV3'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'
  union all
  select 'PolicyNumber'
  union all
  select 'Division'
  union all
  select 'Class'
  union all
  select 'mapErrorCode'

  IF @varTableName IN ('DataIOCaseCustomizationChange','DataIOCaseCustomizationChangeV2')
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'SourcePolicyID'

  IF @varTableName ='DataIOPolicyCurrent'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'SourcePolicyID' Union All
  SELECT 'mapRecordType'


  IF @varTableName = 'DataIOTCSRecord8'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'EmployeeID'

  IF @varTableName IN ('DataIOPayDedDetailAA','DataIOPayDedDetailBB','DataIOPayDedDetailCC')
	INSERT INTO #tmpIDFields (IDField)
	SELECT 'PayrollEmployeeID'
	UNION ALL
	SELECT 'Filler1'

  IF @varTableName = 'DataIOImportCampera'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'

  IF @varTableName = 'DataIOImportCamperaV2'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'MemberID'

  IF @varTableName = 'DataIOiMaxCustomVBView'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'SourceGroupID'
  UNION ALL
  SELECT 'SourcePolicyID'

  IF @varTableName = 'DataIOiMaxColonialPolicyChange'
  INSERT INTO #tmpIDFields (IDField)
  SELECT 'SourceGroupID'
  UNION ALL
  SELECT 'SourcePolicyID'

  --IF @varTableName = 'DataIOiMaxCategory'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'MemberID'
  --UNION ALL
  --SELECT 'CategoriesId'
  --union all
  --SELECT 'Name'

  --if @varTableName = 'DataIOiMaxFileMetaData'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'SenderID'
  --UNION ALL
  --SELECT 'SentDate'
  --union all
  --SELECT 'SentTime'

  --if @varTableName = 'DataIOiMaxSponsor'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'SenderID'
  --UNION ALL
  --SELECT 'SponsorId'

  --if @varTableName = 'DataIOiMaxContract'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'ContractID'
  --UNION ALL
  --SELECT 'SponsorId'

  --if @varTableName = 'DataIOiMaxMember'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'MemberID'

  --if @varTableName = 'DataIOiMaxPhoneNumber'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'MemberID'
  --UNION ALL
  --SELECT 'PhoneNumberType'
  --UNION ALL
  --SELECT 'EmergencyContactID'
  --UNION ALL
  --SELECT 'PhoneNumber'
  --union all
  --SELECT 'BeneficiaryID'


  --if @varTableName = 'DataIOiMaxCarrierIdentifier'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'CarrierIdentifiersId'

  --if @varTableName = 'DataIOiMaxBenefit'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'BenefitID'
  --UNION ALL
  --SELECT 'MemberID'
  --UNION ALL
  --SELECT 'BenefitType'

  --if @varTableName = 'DataIOiMaxBeneficiary'
  --INSERT INTO #tmpIDFields (IDField)
  --SELECT 'BeneficiaryId'


      -- Get field names and their datatypes for the current table
      INSERT INTO #tmpColumns (Name, xType)
       SELECT '[' + c.Name + ']', c.system_type_id
       FROM sys.columns c
       INNER JOIN sys.objects o
        ON c.object_ID = o.object_ID
       WHERE o.type = 'U'
        AND o.Name = @varTableName
        AND c.Name NOT IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapJobRunLogID', 'mapDirectionFlag', 'mapSystemID', 'mapClientID')
		and (c.Name not in ('mapErrorCode') or exists (select *
															from #tmpIDFields
															where IDField = 'mapErrorCode'))
        --AND c.Name NOT IN ('mapRecordID', 'mapDataChangeDate', 'mapJobID', 'mapJobRunLogID', 'mapDirectionFlag', 'mapSystemID', 'mapClientID', 'mapErrorCode')

		update #tmpIDFields
		set xType = #tmpColumns.xType
		from #tmpIDFields
			inner join #tmpColumns
				on '[' + #tmpIDFields.IDField + ']' = #tmpColumns.Name

      /**********************************************************************************
       Update the Archive table with the most Current Data in the Historic Archive Table
      **********************************************************************************/



SET @varSQLDel = 'DELETE FROM ' + @varArchiveTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@intDirectionFlag as varchar)
SET @varSQLIns = 'INSERT INTO ' + @varArchiveTableName + ' SELECT * FROM ' + @varHistoryTableName + ' WHERE mapJobId=' + CAST(@intJobID as varchar) + ' AND mapDirectionFlag=' + CAST(@intDirectionFlag as varchar) + ' AND mapArchiveIsCurrent=1'












IF (@intPrintSQLOnly = 1)
BEGIN
  EXEC sp_PrintVarCharMax @varSQLDel
  EXEC sp_PrintVarCharMax @varSQLIns
END
ELSE
BEGIN  
  SET @dtStart = GETDATE()
  EXEC (@varSQLDel)
  SET @intRowCount = @@ROWCOUNT
  SET @dtEnd = GETDATE()
  EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'DELETE', @varSPName, @varArchiveTableName, @intRowCount, @dtStart, @dtEnd, 'Clear Archive Table'
  
    SET  @varLogMsg = 'Deleted data from archive table:' + @varArchiveTableName 
    IF @intPrintSQLOnly = 1
		BEGIN
		SET  @varLogMsg = 'Print Deleted data from archive table:' + @varArchiveTableName 
		End
    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


  SET @dtStart = GETDATE()
  EXEC (@varSQLIns)
  SET @intRowCount = @@ROWCOUNT
  SET @dtEnd = GETDATE()
  EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'INSERT', @varSPName, @varArchiveTableName, @intRowCount, @dtStart, @dtEnd, 'Populate Archive Table'

    SET  @varLogMsg = 'Inserted data into archive table:' + @varArchiveTableName 
    IF @intPrintSQLOnly = 1
		BEGIN
		SET  @varLogMsg = 'Print Inserted data into archive table:' + @varArchiveTableName 
		End
    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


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

create table #DuplicateCurrentRecords
(
	KeyFieldCombo varchar(max),
	DuplicateCount int
)

create table #DuplicateArchiveRecords
(
	KeyFieldCombo varchar(max),
	DuplicateCount int
)


 --Determine Join Clause
 SET @varJoinFields=NULL

 SELECT @varJoinFields = CASE
WHEN xType IN (106, 108) THEN
  COALESCE(@varJoinFields + ' AND ', '') +  'ISNULL(CONVERT(varchar(255), A.' + [IDField] + '),'''')=ISNULL(CONVERT(varchar(255), B.' + [IDField] + '),'''')'
 ELSE
  COALESCE(@varJoinFields + ' AND ', '') +  'A.' + [IDField] + ' = B.' + [IDField] 
 END
 FROM #tmpIDFields

set @varJoinKeyFieldsOnly = null

 SELECT @varJoinKeyFieldsOnly = CASE
WHEN xType IN (106, 108) THEN
  COALESCE(@varJoinKeyFieldsOnly + ' AND ', '') +  'ISNULL(CONVERT(varchar(255), A.' + [IDField] + '),'''')=ISNULL(CONVERT(varchar(255), B.' + [IDField] + '),'''')'
 ELSE
  COALESCE(@varJoinKeyFieldsOnly + ' AND ', '') +  'A.' + [IDField] + ' = B.' + [IDField] 
 END
 FROM #tmpIDFields
 where IDField like '%KeyField%'
 and (@varTableName not like '%LargeKeys%'
	or (@varTableName like '%LargeKeys%'
		and IDField not like '%KeyField3%'
		)
	)

select @varJoinKeyFieldsOnly = isnull(@varJoinKeyFieldsOnly,'1=1')

set @varJoinFieldsCommas = null



 SELECT @varJoinFieldsCommas = CASE
WHEN xType IN (106, 108) THEN
  COALESCE(@varJoinFieldsCommas + ',', '') +  [IDField]
 ELSE
  COALESCE(@varJoinFieldsCommas + ',', '') +  [IDField]
 END
 FROM #tmpIDFields

 select @varJoinFieldsCombo = null

  SELECT @varJoinFieldsCombo = CASE
WHEN xType IN (106, 108) THEN
  COALESCE(@varJoinFieldsCombo + ' + ''~'' +', '') +  'isnull(convert(varchar(255),' + [IDField] + '),'''')'
 ELSE
  COALESCE(@varJoinFieldsCombo + ' + ''~'' +', '') +  'isnull(convert(varchar(255),' + [IDField] + '),'''')'
 END
 FROM #tmpIDFields

  select @varJoinFieldsHeader = null

  SELECT @varJoinFieldsHeader = CASE
WHEN xType IN (106, 108) THEN
  COALESCE(@varJoinFieldsHeader + '~', '') +  [IDField]
 ELSE
  COALESCE(@varJoinFieldsHeader + '~', '') +  [IDField]
 END
 FROM #tmpIDFields

declare @AllFields varchar(max) = null

SELECT @AllFields = COALESCE(@AllFields + ',', '') +  [Name]  
 FROM #tmpColumns  


 --SELECT @varJoinFields = COALESCE(@varJoinFields + ' AND ', '') +  'ISNULL(convert(varchar(255),A.' + [IDField] + '),'''')=ISNULL(convert(varchar(255),B.' + [IDField] + '),'''')' FROM #tmpIDFields

 --SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
 --SET @varJoinFields = @varJoinFields + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
 --SET @varJoinFields = @varJoinFields + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)
 --SET @varJoinFields = @varJoinFields + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)


 --JG - Added logic when defining @varFieldChangeList
 SET @varFieldChangeList=NULL
SELECT @varFieldChangeList = CASE
WHEN xType IN (106, 108) THEN
  COALESCE(@varFieldChangeList + ' AND ', '') +  'ISNULL(CONVERT(varchar(255), A.' + [Name] + '),'''')=ISNULL(CONVERT(varchar(255), B.' + [Name] + '),'''')'
 ELSE
  COALESCE(@varFieldChangeList + ' AND ', '') +  'A.' + [Name] + ' = B.' + [Name]
 END
 FROM #tmpColumns

declare @varIndexFields varchar(max) = null

SELECT @varIndexFields = 
  COALESCE(@varIndexFields + ',', '') +  [IDField]
 FROM #tmpIDFields

	declare @createTempDataIOTableSQL varchar(max)
	declare @createTempArchiveDataIOTableSQL varchar(max)
	declare @createTempCombinedSQL varchar(max)

select @createTempDataIOTableSQL = 'Select * into #TempDataIO from ' + @varTableName + ' where mapJobID = ' + CAST(@intJobID AS VARCHAR(10))  + ' AND mapDirectionFlag=' + CAST(@intDirectionFlag as varchar)

if @varTableName not like '%LargeKeys%'
begin
	select @createTempDataIOTableSQL = @createTempDataIOTableSQL + '
		create index ix_TempDataIO on #TempDataIO (' + @varIndexFields + ')'
end
else
begin
	select @createTempDataIOTableSQL = @createTempDataIOTableSQL + + '
	create index ix_TempDataIO on #TempDataIO (KeyField1, KeyField2)'

end

 

select @createTempArchiveDataIOTableSQL = 'select * into #TempArchiveDataIO from ' + @varArchiveTableName + ' where mapJobID = ' + CAST(@intJobID AS VARCHAR(10))  

if @varTableName not like '%LargeKeys%'
begin
	select @createTempArchiveDataIOTableSQL = @createTempArchiveDataIOTableSQL + ' 
	create index ix_ArchiveTempDataIO on #TempArchiveDataIO (' + @varIndexFields + ')'
end
else
begin
	select @createTempArchiveDataIOTableSQL = @createTempArchiveDataIOTableSQL + ' 
	create index ix_ArchiveTempDataIO on #TempArchiveDataIO (KeyField1, KeyField2)'

end
select @createTempCombinedSQL = @createTempDataIOTableSQL + ' 
' + @createTempArchiveDataIOTableSQL

declare @CheckDuplicateCurrentCountSQL varchar(max) = 'insert into #DuplicateCurrentRecords select ' + @varJoinFieldsCombo + ', count(*) from #TempDataIO group by ' + @varJoinFieldsCommas + ' having count(*) > 1'
declare @CheckDuplicateArchiveCountSQL varchar(max) = 'insert into #DuplicateArchiveRecords select ' + @varJoinFieldsCombo + ', count(*) from #TempArchiveDataIO group by ' + @varJoinFieldsCommas + ' having count(*) > 1'


 --Perform full outer join on DataIO table and corresponding Archive Table and place in Temp Table

 SET @varSelectStatement = 'set ansi_warnings off ' + @createTempCombinedSQL + '  
  select ' + @AllFields + '
  		into #MissingArchive
  		from #TempDataIO A
		WHERE ISNULL(A.mapActionCode,''A'') <> ''TC   ''
		except
		select ' + @AllFields + '
		from #TempArchiveDataIO B

		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''insert into #MissingArchive'', 1, -1, 0


		select ' + @AllFields + '
		into #MissingCurrent
		from #TempArchiveDataIO B
		except
		select ' + @AllFields + '
		from #TempDataIO A
		WHERE ISNULL(A.mapActionCode,''A'') <> ''TC   ''

		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''insert into #MissingCurrent'' , 1, -1, 0
	'


	select @varSelectStatement = @varSelectStatement + '
		  select *
		  into #MissingAll
		  from #MissingArchive

		  union

		  select *
		  from #MissingCurrent

		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''insert into #MissingAll'' , 1, -1, 0
	'

if @varTableName not like '%CalcKeys%' and @varTableName not like '%LargeKeys%'
begin
	select @varSelectStatement = @varSelectStatement + '
		create index ix_MissingArchive on #MissingAll (' + @varIndexFields + ')
		'
end
else
begin
	select @varSelectStatement = @varSelectStatement + '
		create index ix_MissingArchive on #MissingAll (KeyField1, KeyField2, mapRecordType)
		'

end



select @varSelectStatement = @varSelectStatement + '

		INSERT INTO #AllRecords 
		select A.mapRecordID, B.mapRecordID, 1
		from #TempDataIO A
			inner join #TempArchiveDataIO B
				on ' + @varJoinFields + '
		where not exists (select *
						from #MissingAll
						where ' + replace(@varJoinFields,'B.','#MissingAll.') + '
		and ISNULL(A.mapActionCode,''A'') <> ''TC   '')

		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''insert into #AllRecords 1'' , 1, -1, 0


		INSERT INTO #AllRecords 
		select A.mapRecordID, B.mapRecordID, 0
		from #TempDataIO A
			inner join #TempArchiveDataIO B
				on ' + @varJoinFields + '
		where ISNULL(A.mapActionCode,''A'') <> ''TC   ''
		and (
			exists (select *
						from #MissingAll
						where ' + replace(@varJoinFields,'B.','#MissingAll.') + ')
			)

		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''insert into #AllRecords 2'' , 1, -1, 0


		INSERT INTO #AllRecords 
		select A.mapRecordID, null, 0
		from #TempDataIO A
		where ISNULL(A.mapActionCode,''A'') <> ''TC   ''
		and not exists (select *
							from #TempArchiveDataIO B
							where ' + @varJoinFields + ')

		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''insert into #AllRecords 3'' , 1, -1, 0


		INSERT INTO #AllRecords 
		select null, B.mapRecordID, 0
		from #TempArchiveDataIO B
		where not exists (select *
							from #TempDataIO A
							where ' + @varJoinFields + '
								and ISNULL(A.mapActionCode,''A'') <> ''TC   '')
		' + @CheckDuplicateCurrentCountSQL + '
		' + @CheckDuplicateArchiveCountSQL


 --SET @varSelectStatement = @createTempCombinedSQL + '
 -- INSERT INTO #AllRecords '
 --SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'
 --SET @varSelectStatement = @varSelectStatement + ' FROM #TempDataIO AS A FULL OUTER JOIN #TempArchiveDataIO AS B'
 --SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
 --SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.mapActionCode,''A'') <> ''' + ISNULL(@varTermedChangedFlag,'TC') + ''''


 --SET @varSelectStatement = 'INSERT INTO #AllRecords '
 --SET @varSelectStatement = @varSelectStatement + 'SELECT A.mapRecordID,B.mapRecordID,Match = CASE WHEN (' + ISNULL(@varFieldChangeList,'1=1') + ') THEN 1 ELSE 0 END'
 --SET @varSelectStatement = @varSelectStatement + ' FROM ' + @varTableName + ' AS A FULL OUTER JOIN ' + @varArchiveTableName + ' AS B'
 --SET @varSelectStatement = @varSelectStatement + ' ON ' + @varJoinFields
 --SET @varSelectStatement = @varSelectStatement + ' WHERE ISNULL(A.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
 --SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapDirectionFlag],' + CAST(@intDirectionFlag AS VARCHAR) + ')=' + CAST(@intDirectionFlag AS VARCHAR)
 --SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)
 --SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(B.[mapJobId],' + CAST(@intJobID AS VARCHAR) + ') =' + CAST(@intJobID AS VARCHAR)
 --SET @varSelectStatement = @varSelectStatement + ' AND ISNULL(A.mapActionCode,''A'') <> ''' + ISNULL(@varTermedChangedFlag,'TC') + ''''

    IF (@intPrintSQLOnly = 0)
	BEGIN
		SET @dtStart = GETDATE()
		EXEC (@varSelectStatement)
		SET @intRowCount = @@ROWCOUNT
		SET @dtEnd = GETDATE()
		EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'INSERT', @varSPName, '#AllRecords', @intRowCount, @dtStart, @dtEnd, 'Create Temp Result Set Used For Record Comparison'


		--IF EXISTS(SELECT COUNT(CurrentDataIORecordID)FROM #AllRecords GROUP BY CurrentDataIORecordID HAVING COUNT(CurrentDataIORecordID) > 1 )
		--Begin
		--	Set @DuplicatesError = 'There are duplicate Key Fields ' + @varTableName + ' - the Archiving process cannot be completed for duplicates!'
		--	RAISERROR(@DuplicatesError,16,1)
		--End

		--IF EXISTS(SELECT COUNT(ArchiveDataIORecordID)FROM #AllRecords GROUP BY ArchiveDataIORecordID HAVING COUNT(ArchiveDataIORecordID) > 1 )
		--Begin
		--	Set @DuplicatesError = 'There are duplicate Key Fields ' + @varArchiveTableName + ' - the Archiving process cannot be completed for duplicates!'
		--	RAISERROR(@DuplicatesError,16,1)
		--End

		IF EXISTS(SELECT * FROM #DuplicateCurrentRecords  )
		Begin
			Set @DuplicatesError = 'There are duplicate Key Fields ' + @varTableName + ' - the Archiving process cannot be completed for duplicates!'
		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @DuplicatesError, 1, -1, @@ERROR
			
		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, 'Duplicate Details: ', 1, -1, @@ERROR

		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varJoinFieldsHeader, 1, -1, @@ERROR
			

			select @DuplicateDetails = null
			
			select @DuplicateDetails = COALESCE(@DuplicateDetails + ',', '') + KeyFieldCombo
			FROM #DuplicateCurrentRecords

		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @DuplicateDetails, 1, -1, @@ERROR

			select @DuplicatesError = 'Duplicate Key Fields:  ' + @DuplicateDetails

			RAISERROR(@DuplicatesError,16,1)
		End

		IF EXISTS(SELECT * FROM #DuplicateArchiveRecords  )
		Begin
			Set @DuplicatesError = 'There are duplicate Key Fields in archive table: ' + @varArchiveTableName + ' - the Archiving process cannot be completed for duplicates!'
		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @DuplicatesError, 1, -1, @@ERROR

		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, 'Duplicate Details: ', 1, -1, @@ERROR
		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varJoinFieldsHeader, 1, -1, @@ERROR

			select @DuplicateDetails = null
			
			select @DuplicateDetails = COALESCE(@DuplicateDetails + ',', '') + KeyFieldCombo
			FROM #DuplicateArchiveRecords

		    EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @DuplicateDetails, 1, -1, @@ERROR

			select @DuplicatesError = 'Duplicate Key Fields:  ' + @DuplicateDetails

			RAISERROR(@DuplicatesError,16,1)
		End

		-- lsh 4/28/16 - Added indexes
		create index ix_AllRecords_CurrentDataIORecordID on #AllRecords (CurrentDataIORecordID)
		create index ix_AllRecords_ArchiveDataIORecordID on #AllRecords (ArchiveDataIORecordID)
		CREATE NONCLUSTERED INDEX ix_AllRecords on #AllRecords (CurrentDataIORecordID) 
			include (ArchiveDataIORecordID,Match)
		CREATE NONCLUSTERED INDEX ix_AllRecords_MatchCurrentDataIORecordIDArchiveDataIORecordID
			ON #AllRecords ([Match],[CurrentDataIORecordID],[ArchiveDataIORecordID])

		SET  @varLogMsg = 'Created indexes on #AllRecords table' 
		IF @intPrintSQLOnly = 1
			BEGIN
			SET  @varLogMsg = 'Print Created indexes on AllRecords table' 
			End
		EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	END
    ELSE
	BEGIN
		PRINT ('CREATE TABLE #AllRecords (CurrentDataIORecordID bigint,ArchiveDataIORecordID bigint,Match bit)')
		PRINT ('CREATE TABLE #DuplicateCurrentRecords (KeyFieldCombo varchar(max),DuplicateCount int)')
		PRINT ('CREATE TABLE #DuplicateArchiveRecords (KeyFieldCombo varchar(max),DuplicateCount int)')
		EXEC sp_PrintVarCharMax @varSelectStatement
		-- lsh 4/28/16 - Added indexes
		print ('create index ix_AllRecords_CurrentDataIORecordID on #AllRecords (CurrentDataIORecordID)')
		print ('create index ix_AllRecords_ArchiveDataIORecordID on #AllRecords (ArchiveDataIORecordID)')
		print ('CREATE NONCLUSTERED INDEX ix_AllRecords on #AllRecords (CurrentDataIORecordID) 
			include (ArchiveDataIORecordID,Match)')
		print ('		CREATE NONCLUSTERED INDEX ix_AllRecords_MatchCurrentDataIORecordIDArchiveDataIORecordID
			ON #AllRecords ([Match],[CurrentDataIORecordID],[ArchiveDataIORecordID])')


		exec sp_PrintVarCharMax @CheckDuplicateCurrentCountSQL
		exec sp_PrintVarCharMax @CheckDuplicateArchiveCountSQL

		print ('select * from #DuplicateCurrentRecords')
		print ('select * from #DuplicateArchiveRecords')

	END



      /**********************************************************************************
      Perform the Updates to the History Table
      **********************************************************************************/


DECLARE @varSQLUpdateDeletes VARCHAR(MAX)
DECLARE @varSQLUpdateChanges VARCHAR(MAX)
DECLARE @varSQLUpDateNoChange VARCHAR(MAX)
DECLARE @varSQLInsertNewChanged VARCHAR(MAX)
DECLARE @varSQLSelectNewChanged VARCHAR(MAX)
DECLARE @varFieldSelectList VARCHAR(MAX)
DECLARE @varFieldInsertList VARCHAR(MAX)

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
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NULL
	 
	 		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''Update Deletes complete'' , 1, -1, 0
	 '


    --Update Changes
     SET @varSQLUpdateChanges = ' UPDATE H  SET  H.mapArchiveEndDate = GetDate(),H.mapArchiveIsCurrent=0 FROM ' + @varHistoryTableName + ' H
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0
	 
	 		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''Update Changes complete'' , 1, -1, 0

	 '

    --Update No Change
     SET @varSQLUpDateNoChange = ' UPDATE H  SET  H.mapArchiveEndLogID= '  + CAST(@intJobRunLogID AS VARCHAR(10))
    + ' FROM ' + @varHistoryTableName + ' H
     INNER JOIN #AllRecords A ON H.mapRecordId = A.ArchiveDataIORecordID
     WHERE A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=1
	 
	 		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''Update no change complete'' , 1, -1, 0

	 '


    -- New/Changed Records Inserts
    SELECT @varFieldInsertList = COALESCE(@varFieldInsertList + ',', '') +  [Name] FROM #tmpColumns
    SELECT @varFieldSelectList = COALESCE(@varFieldSelectList + ',C.', '') +  [Name] FROM #tmpColumns


   SET @varSQLInsertNewChanged = ' INSERT INTO ' + @varHistoryTableName +
           ' (mapArchiveBeginDate, mapJobID, mapJobRunLogID, mapArchiveBeginLogID,mapArchiveEndLogID,mapArchiveIsCurrent,mapArchiveIsDeleted,mapDirectionFlag, mapSystemID, mapClientID, '

	select @varSQLInsertNewChanged = @varSQLInsertNewChanged + 'mapErrorCode, '
	where not exists (select *
						from #tmpIDFields
						where IDField = 'mapErrorCode')

	select @varSQLInsertNewChanged = @varSQLInsertNewChanged + @varFieldInsertList  + ') '

   --SET @varSQLInsertNewChanged = ' INSERT INTO ' + @varHistoryTableName +
   --        ' (mapArchiveBeginDate, mapJobID, mapJobRunLogID, mapArchiveBeginLogID,mapArchiveEndLogID,mapArchiveIsCurrent,mapArchiveIsDeleted,mapDirectionFlag, mapSystemID, mapClientID, mapErrorCode, '
   --+  @varFieldInsertList  + ') '



   SET @varSQLSelectNewChanged = '
            SELECT GetDate(), C.mapJobID, C.mapJobRunLogID,C.mapJobRunLogID,C.mapJobRunLogID,1,0, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, '

	select @varSQLSelectNewChanged = @varSQLSelectNewChanged + 'C.mapErrorCode, '
	where not exists (select *
						from #tmpIDFields
						where IDField = 'mapErrorCode')

	select @varSQLSelectNewChanged = @varSQLSelectNewChanged +@varFieldSelectList
   + ' FROM ' + @varTableName + ' C
     INNER JOIN #AllRecords A ON C.mapRecordId = A.CurrentDataIORecordID
     WHERE (A.ArchiveDataIORecordID IS NULL AND A.CurrentDataIORecordID IS NOT NULL) OR
     (A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0)
	 
	 		exec sp_dp_LogDataProcessorState ' 
			+ convert(varchar(max),@intJobID) + ',' 
			+ convert(varchar(max),@intJobRunLogID) 
			+ ', 0,' 
			+ '''' + convert(varchar(max),@varSPName) + ''','
			+ '''Update insert new change complete'' , 1, -1, 0
	 
	 '

   --SET @varSQLSelectNewChanged = '
   --         SELECT GetDate(), C.mapJobID, C.mapJobRunLogID,C.mapJobRunLogID,C.mapJobRunLogID,1,0, C.mapDirectionFlag, C.mapSystemID, C.mapClientID, C.mapErrorCode, '
   --+ @varFieldSelectList
   --+ ' FROM ' + @varTableName + ' C
   --  INNER JOIN #AllRecords A ON C.mapRecordId = A.CurrentDataIORecordID
   --  WHERE (A.ArchiveDataIORecordID IS NULL AND A.CurrentDataIORecordID IS NOT NULL) OR
   --  (A.ArchiveDataIORecordID IS NOT NULL AND A.CurrentDataIORecordID IS NOT NULL AND A.Match=0)'

    IF (@intPrintSQLOnly = 0)
     BEGIN
       BEGIN TRANSACTION
              
      SET @dtStart = GETDATE()
      EXEC (@varSQLUpdateDeletes)
      SET @intRowCount = @@ROWCOUNT
      SET @dtEnd = GETDATE()
      EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'UPDATE', @varSPName, @varHistoryTableName, @intRowCount, @dtStart, @dtEnd, 'Update Deleted Records in History Table'    
      
	SET  @varLogMsg = 'Executed SQL Update-Deletes' 
	IF @intPrintSQLOnly = 1
		BEGIN
		SET  @varLogMsg = 'Print Executed SQL Update-Deletes' 
		End
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


      SET @dtStart = GETDATE()
      EXEC (@varSQLUpdateChanges)
      SET @intRowCount = @@ROWCOUNT
      SET @dtEnd = GETDATE()
      EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'UPDATE', @varSPName, @varHistoryTableName, @intRowCount, @dtStart, @dtEnd, 'Update Changed Records in History Table'
      
	SET  @varLogMsg = 'Executed SQL Update-Changes' 
	IF @intPrintSQLOnly = 1
		BEGIN
		SET  @varLogMsg = 'Print Executed SQL Update-Changes' 
		End
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


      SET @dtStart = GETDATE()
      EXEC (@varSQLUpDateNoChange)
      SET @intRowCount = @@ROWCOUNT
      SET @dtEnd = GETDATE()
      EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'UPDATE', @varSPName, @varHistoryTableName, @intRowCount, @dtStart, @dtEnd, 'Update Unchanged Records in History Table'

	SET  @varLogMsg = 'Executed SQL Update-No Change' 
	IF @intPrintSQLOnly = 1
		BEGIN
		SET  @varLogMsg = 'Print Executed SQL Update-No Change' 
		End
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	  SET @dtStart = GETDATE()
      EXEC (@varSQLInsertNewChanged + @varSQLSelectNewChanged )
      SET @intRowCount = @@ROWCOUNT
      SET @dtEnd = GETDATE()
      EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'INSERT', @varSPName, @varHistoryTableName, @intRowCount, @dtStart, @dtEnd, 'Insert New/Changed Records in History Table'
      
	SET  @varLogMsg = 'Executed SQL Inserted new changed' 
	IF @intPrintSQLOnly = 1
		BEGIN
		SET  @varLogMsg = 'Print Executed SQL Inserted new changed' 
		End
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


      COMMIT TRANSACTION
      
		SET @dtStart = GETDATE()
		EXEC (@varSQLDel)
		SET @intRowCount = @@ROWCOUNT
		SET @dtEnd = GETDATE()
		EXEC sp_insert_mapJobTableCommandLog @intJobID, @intJobRunLogID, 'DELETE', @varSPName, @varArchiveTableName, @intRowCount, @dtStart, @dtEnd, 'Clear Archive Table'

     END
    ELSE
     BEGIN
      EXEC sp_PrintVarCharMax @varSQLUpdateDeletes
      EXEC sp_PrintVarCharMax @varSQLUpdateChanges
      EXEC sp_PrintVarCharMax @varSQLUpDateNoChange
      EXEC sp_PrintVarCharMax @varSQLInsertNewChanged
      EXEC sp_PrintVarCharMax @varSQLSelectNewChanged
      PRINT (' DROP TABLE #AllRecords')
      PRINT (' DROP TABLE #DuplicateCurrentRecords')
      PRINT (' DROP TABLE #DuplicateArchiveRecords')
      EXEC sp_PrintVarCharMax  @varSQLDel
     END

   DROP TABLE #tmpColumns
   DROP TABLE #tmpIDFields
   DROP TABLE #AllRecords
   drop table #DuplicateCurrentRecords
   drop table #DuplicateArchiveRecords


   
   
END

    SET  @recordPosition = @recordPosition + 1


 END


  SET  @varLogMsg = 'sp_BATL_Archive completed'
  EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
 END




ELSE
 BEGIN
  SET  @varLogMsg = 'Skip archive due to TestMode'
  EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
 END



END TRY
   BEGIN CATCH

   IF (@@TRANCOUNT>0 AND @intPrintSQLOnly = 0) ROLLBACK TRANSACTION

      --Get the SP Name
   SELECT @varSPName = object_name(@@PROCID)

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

GO

EXEC DBA.StageToDBO

GO