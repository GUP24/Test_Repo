create procedure stage.sp_JobLogic_bSwift_AthensClarkeCounty_P01_V2    
(    
 @intClientID  as int,    
 @intJobID  as int,    
 @intSystemID  as int,    
 @intJobRunLogID  as int,    
 @intTestMode  as int,    
 @intAuditMode  as int,    
 @intTrackChanges as int    
)    
    
AS    
    
/******************************************************************    
Purpose :    
    
Returns : None    
    
Authors : Richard W. Collins    2016-06-09        
   QC#205977 - New Payroll interface for 2016-17 plan year    
    
History :  Update HSA record under the Dependent 
Record as requested by QC207480 - Ray Shannon    22-09-2017 
    
Notes :    
    
*******************************************************************/    
    
DECLARE @intError  int    
DECLARE @varMessage  varchar(255)    
DECLARE @varSPName  varchar(50)    
DECLARE @varStoredProc varchar(200)    
DECLARE @varLogMsg  varchar(500)    
DECLARE @vcRegValue  VARCHAR(255)    
DECLARE @dtePlanYearEndDate as datetime    
DECLARE @runDate   datetime    
declare @varPlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank varchar(255)    
    
    
    
    
    
BEGIN TRY    
    
SET @varSPName = OBJECT_NAME(@@PROCID)     
    
    
    
    
/******************************************************************    
  Get JobRunLogID    
*******************************************************************/    
    
    
EXEC sp_mapGetDBRegValue @intClientID,    
       @intJobID,    
       'CurrentJobRunLogID',    
       @vcRegValue OUTPUT    
           
SET  @intJobRunLogID = @vcRegValue    
SET  @vcRegValue = NULL    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
    
/******************************************************************    
  Set Run Date    
*******************************************************************/    
SET @varLogMsg = 'Set Run Date'    
    
EXEC sp_mapGetDBRegValue @intClientID,    
       @intJobID,    
       'JobRunDate',    
       @vcRegValue OUTPUT    
    
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)    
BEGIN    
 SET @runDate = GetDate()    
END    
ELSE    
BEGIN    
 SET @runDate = CONVERT(datetime, @vcRegValue)    
END    
    
SET @vcRegValue = NULL    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    
    
    
/******************************************************************    
   Determine if we are running AE logic    
*******************************************************************/    
    
SET @varLogMsg = 'Determine if we are running AE logic'    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
DECLARE @bAE BIT = 0    
    
EXEC sp_mapGetDBRegValue @intClientID,    
    @intJobID,    
    'AE',    
    @vcRegValue OUTPUT    
    
    
    
IF ISNULL(@vcRegValue,0) = 1    
BEGIN    
  SET @bAE = 1    
  SET @varLogMsg = 'AE Logic = ON'    
END    
ELSE    
BEGIN    
SET @bAE = 0    
  SET @varLogMsg = 'AE Logic = OFF'    
END    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
/******************************************************************    
   Retrieve PlanYearEndDate    
*******************************************************************/    
    
SET @varLogMsg = 'Retrieve PlanYearEndDate'    
    
    
    
EXEC sp_mapGetDBRegValue @intClientID,    
       @intJobID,    
       'DMR_PlanYearEndDate',    
       @vcRegValue OUTPUT    
    
IF (@vcRegValue IS NOT NULL AND ISDATE(@vcRegValue) != 0)    
BEGIN    
 SET @dtePlanYearEndDate = CONVERT(datetime, @vcRegValue)    
END    
ELSE    
BEGIN    
  RAISERROR('No DMR_PlanYearEndDate registry key dated', 16, 1)    
END    
      
    
SET @varLogMsg =  @varLogMsg + ' = ' + CAST(@dtePlanYearEndDate as varchar)    
    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
/******************************************************************    
  Get PlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank    
*******************************************************************/    
    
    
EXEC sp_mapGetDBRegValue @intClientID,    
       @intJobID,    
       'PlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank',    
       @vcRegValue OUTPUT    
           
SET  @varPlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank = @vcRegValue    
SET  @vcRegValue = NULL    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
    
/* lsh 10/7/16 - Convert comma separated list of plan id's to exclude into records in a temporary    
table.    
*/    
    
DECLARE @AttributeIDsXML AS XML    
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@varPlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #PlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank    
(    
 PlanID  int    
)    
    
insert into #PlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank    
SELECT root.x.value('.', 'INT') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)    
    
    

/******************************************************************    
This code reports the employee HSA record under the Dependent 
Record as requested by QC207480 - Ray Shannon     
******************************************************************/    
    
--SET @varLogMsg = 'Add Employee HSA record ba to file under Dependent'    
    
--INSERT INTO DataIOGenericBSWIFT
--(
--	 mapDataChangeDate
--	,mapJobID
--	,mapJobRunLogID
--	,mapDirectionFlag
--	,mapSystemID
--	,mapClientID
--	,mapRecordType
--	,mapErrorCode
--	,KeyField1
--	,KeyField2
--	,KeyField3
--	,Field1
--	,Field2
--	,Field3

--	,Field4
--	,Field5
--	,Field6
--	,Fie
--ld7
--	,Field8
--	,Field9
--	,Field10
--	,Field147
--	,Field149
--	,Field150
--)
--SELECT DISTINCT EMP.mapDataChangeDate
--	,EMP.mapJobID
--	,EMP.mapJobRunLogID
--	,EMP.mapDirectionFlag
--	,EMP.mapSystemID
--	,EMP.mapClientID
--	,EMP.mapRecordType
--	,EMP.mapErrorCode
--	,EMP.KeyField1
--	,EMP.KeyField2 + 'D'
--	,EMP.KeyField3 
--	,EMP.Field1
--	,EMP.Field2
--	,EMP.Field3
--	,EMP.Field4
--	,EMP.Field5
--	,EMP.Field6
--	,EMP.Field7
--	,EMP.Field8
--	,EMP.Field9
--	,EMP.Field10
--	,EMP.Field147
--	,EMP.Field149
--	,EMP.Field150
--FROM DataIOGenericBSWIFT EMP
--INNER JOIN DataIOGenericBSWIFT DEP
--	ON EMP.MapJobID = DEP.MapJobID
--	AND EMP.field2 = DEP.field2

--WHERE EMP.mapJobID = @intJobID
--	AND EMP.field1 = 'E'
--	AND DEP.field1 = 'D'
--	AND EMP.field3 = 'HSA'  

--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))        
--EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
       
/******************************************************************    
   Field4 Mapping = PlanCode = fs    
   --Defaults to N, coding below sets value to 'Y'    
   when a coverage end date is present and the value is later    
   than plan year end date    
*******************************************************************/    
    
/* lsh 10/3/16 - QC #205977 - Changed coverage end date check below to equals from    
less than or equals.  Also, removed join to DataIOMemberAdditionalInfo and carAthensClarkeP01.    
*/    
    
--SET @varLogMsg = ' Field4 Mapping = PlanCode = fs'    
    
--UPDATE DI    
--SET Field4 = 'Y'    
--FROM DataIOGenericBSWIFT DI    
--  INNER JOIN DataIOMember ME     
--    ON ME.MemberID = DI.KeyField1    
-- AND ME.mapJobID = DI.mapJobID    
--INNER JOIN DataIOMemberCoverage MC    
--ON ME.MemberID = MC.MemberID    
--AND ME.mapJobID = MC.mapJobID    
--AND MC.mapErrorCode IS NULL    
--AND MC.PendingCoverageFlag=0    
--and DI.Field150 = MC.PlanID    
--AND ISNULL(MC.CoverageEndDate,'12/31/9999') = CONVERT(datetime, @dtePlanYearEndDate)    
--  --INNER JOIN DataIOMemberAdditionalInfo MA    
--  --  ON ME.MemberID = Ma.MemberID    
--  --  AND ME.mapJobID = Ma.mapJobID    
----INNER JOIN carAthensClarkeP01 carP01    
----ON MC.PlanID = carP01.PlanID    
----AND (ME.RelationCode = carP01.MemberRelationCode OR carP01.MemberRelationCode IS NULL)    
----AND carP01.mapJobID = ME.mapJobID    
--WHERE DI.mapJobID = @intJobID    
--AND DI.Field3 ='fs'    
--AND ISNULL(MC.CoverageEndDate,'') != ''    
--AND DI.mapRecordType = 'E'    
    
    
--EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
/******************************************************************    
   Field4 Mapping = PlanCode not fs    
   --Defaults to N, coding below sets value to 'Y'    
   when a coverage end date is present and the value is later    
   than plan year end date    
*******************************************************************/    
    
/* lsh 10/3/16 - QC #205977 - Changed coverage end date check below to equals from    
less than or equals.  Also, removed join to DataIOMemberAdditionalInfo and carAthensClarkeP01.    
*/    
    
    
--SET @varLogMsg = ' Field4 Mapping = PlanCode not fs'    
   
    
--UPDATE DI    
--Set Field4 = 'Y'    
--FROM DataIOGenericBSWIFT DI    
--  INNER JOIN DataIOMember ME     
--    ON ME.MemberID = DI.KeyField1    
-- AND ME.mapJobID = DI.mapJobID    
--INNER JOIN DataIOMemberCoverage MC    
--ON ME.MemberID = MC.MemberID 
--AND ME.mapJobID = MC.mapJobID    
--AND MC.mapErrorCode IS NULL    
--AND MC.PendingCoverageFlag=0    
--and DI.Field150 = MC.PlanID    
--AND convert(datetime,ISNULL(MC.CoverageEndDate,'12/31/9999')) = '12/31/9999'    
--  --INNER JOIN DataIOMemberAdditionalInfo MA    
--  --  ON ME.MemberID = Ma.MemberID    
--  --  AND ME.mapJobID = Ma.mapJobID    
----INNER JOIN carAthensClarkeP01 carP01    
----ON MC.PlanID = carP01.PlanID    
----AND (ME.RelationCode = carP01.MemberRelationCode OR carP01.MemberRelationCode IS NULL)    
----AND carP01.mapJobID = ME.mapJobID    
--WHERE DI.mapJobID = @intJobID    
--AND DI.Field3 !='fs'    
--AND DI.mapRecordType = 'E'    
    
    
--EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
/******************************************************************    
 Update the Emp Subject for 'NonTab' Plans    
*******************************************************************/    
    
IF ISNULL(@bAE,0) = 1    
BEGIN    
    
SET @varLogMsg = 'E Record - Exclude plan for vltd when we are in AE & not future effective'    
    
UPDATE DI    
SET  DI.mapErrorCode   = '200'    
FROM DataIOGenericBSWIFT DI    
    
  INNER JOIN DataIOMember ME    
    ON ME.MemberID = DI.KeyField2    
    AND ME.mapJobID = DI.mapJobID    
    AND ME.mapErrorCode IS NULL    
    
   INNER JOIN DataIOMemberCoverage MC    
  ON MC.MemberId    = DI.KeyField2    
  AND MC.mapErrorCode   IS NULL    
  AND MC.mapJobId    = me.mapjobid    
   AND MC.planid = di.field150    
    
  AND ISNULL(MC.CoverageBeginDate,'12/31/9999') > @rundate    
               
               
WHERE DI.mapJobID    = @intJobID    
AND DI.Field3    = 'vltd'    
AND DI.Field1 = 'E'    
    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
    
    
END    
ELSE    
BEGIN    
    
SET @varLogMsg = 'Non AE Logic'    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
END    
    
    
    
    
/******************************************************************    
    
    
SET Field7 TO NULL for Employee Records where Field7 contains Negative decimal values    
    
    
******************************************************************/    
    
SET @varLogMsg = 'SET Field7 TO NULL for Employee Records where Field7 contains Negative decimal values'    
    
UPDATE DI    
SET Field7 =     
 CASE WHEN ISNUMERIC(Field7) = 1     
    THEN     
      CASE WHEN CAST(Field7 as decimal(18,2)) <0     
        THEN     
          NULL     
 ELSE     
   Field7     
      END     
   ELSE     
     Field7    
  END    
FROM DataIOGenericBSWIFT DI    
WHERE mapJobID = @intJobID    
AND mapRecordType = 'E'    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
    
    
    
/******************************************************************    
    
    
SET Field8 TO NULL for Employee Records where Field8 contains Negative decimal values    
    
    
******************************************************************/    
    
SET @varLogMsg = 'SET Field8 TO NULL for Employee Records where Field7 contains Negative decimal values'    
    
UPDATE DI    
SET Field8 =     
 CASE WHEN ISNUMERIC(Field8) = 1     
    THEN     
      CASE WHEN CAST(Field8 as decimal(18,2)) <0     
        THEN     
          NULL     
 ELSE     
   Field8     
      END     
   ELSE     
     Field8    
  END    
FROM DataIOGenericBSWIFT DI    
WHERE mapJobID = @intJobID    
AND mapRecordType = 'E'    

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))     
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
    
/******************************************************************    
    
    
SET Field7 TO 0.00 for Employee Records where Field7 contains decimal values and the end date    
is populated.    
    
    
******************************************************************/    
    
SET @varLogMsg = 'SET Field7 TO 0.00 for Employee Records where Field7 contains decimal values and the end date is populated'    
    
--UPDATE DI    
--SET Field7 =     
-- CASE WHEN ISNUMERIC(Field7) = 1     
--    THEN     
--      '0.00'    
-- ELSE     
--   Field7     
--  END    
--FROM DataIOGenericBSWIFT DI    
--WHERE mapJobID = @intJobID    
--AND mapRecordType = 'E'    
--and Field6 is not null   
  
UPDATE DI    
SET Field7 =  '0.00'  
 FROM DataIOGenericBSWIFT DI    
WHERE mapJobID = @intJobID    
 AND mapRecordType = 'E'      
 AND Field3 in ( 'fs','depfsa','hsa','clife','lifesp','lifech','crtill')  
 and Field4 = 'N'  
   
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))     
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
/******************************************************************    
    
    
SET Field8 TO 0.00 for Employee Records where Field8 contains decimal values and the end date    
is populated.    
    
    
******************************************************************/    
    
SET @varLogMsg = 'SET Field8 TO 0.00 for Employee Records where Field8 contains decimal values and the end date is populated'    
    
UPDATE DI    
SET Field8 =     
 CASE WHEN ISNUMERIC(Field8) = 1     
    THEN     
      '0.00'    
 ELSE     
   Field8     
  END    
FROM DataIOGenericBSWIFT DI    
WHERE mapJobID = @intJobID    
AND mapRecordType = 'E'    
and Field6 is not null    

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))     
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
    
    
/******************************************************************    
    
    
SET MapErrorCode TO 210 for Employee Records where fields7 and Field8 are both NULLs    
    
    
******************************************************************/    
    
SET @varLogMsg = 'SET MapErrorCode TO 210 for Employee Records where fields7 and Field8 are both NULLs'    
    
UPDATE DI    
SET mapErrorCode = '210'    
FROM DataIOGenericBSWIFT DI    
 inner join #PlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank    
  on Field150 = #PlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank.PlanID    
WHERE mapJobID = @intJobID    
AND mapRecordType = 'E'    
AND mapErrorCode IS NULL    
AND (    
CASE WHEN (ISNUMERIC(Field7) = 1)    
       THEN CASE WHEN ISNULL(Field7,'') = '' THEN NULL ELSE Field7 END ELSE FIELD7 END IS NULL    
    )    
AND (    
CASE WHEN (ISNUMERIC(Field8) = 1)    
       THEN CASE WHEN ISNULL(Field8,'') = '' THEN NULL ELSE Field8 END ELSE Field8 END IS NULL    
    )    
--AND Field150 in (179788, 93370,163062,163081,163082, 122655,179761, 179760)    

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))         
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    


/******************************************************************    
    
    
SET MapErrorCode TO 90 for Employee Records where records are termed and not an AE file    
    
    
******************************************************************/    
IF ISNULL(@bAE,0) = 0    
BEGIN 
    
SET @varLogMsg = 'SET MapErrorCode TO 90 for Employee Records where records are termed and not an AE file'    
    
UPDATE DI    
SET mapErrorCode = '90'    
FROM DataIOGenericBSWIFT DI    
WHERE mapJobID = @intJobID    
AND mapRecordType = 'E'    
AND mapActionCode = 'T'
AND mapErrorCode is null
   

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))         
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    

END
    
    
/*    
    
Remove all commas    
Replace all double spaces with single spaces - Ex: 07762 - dependent Charlotte    
Trim extra spaces at the beginning and end of fields. I could not find a specific example for this one but I will create one for a future test file.    
For SSN field: 
Do not space fill - if the field already has spaces remove them and send it as empty - Ex: 07762 - dependent Charlotte    
Remove any SSNs that start with 000-00-000* - Ex: 04316 all dependents    
Remove any SSNs that start with 999-99-999*. I could not find a specific example for this one but I will create one for a future test file.    
    
*/    
    
/******************************************************************    
    
       Formatting Logic    
       Remove Commas & replace NULLs w/empty string    
    
       Field4 = LName    
       Field5 = FName    
       Field6 = MInitial    
       Field7 = SSN    
       Field9 = Adress 1    
       Field10 = Adress 2    
       Field11 = City    
       Field12 = State    
       Field13 = ZipCode    
           
******************************************************************/    
    
SET @varLogMsg = 'Formatting - Remove Commas'    
    
UPDATE DI    
SET Field4 = CASE WHEN Field4 IS NOT NULL THEN REPLACE(Field4,',','')    
             ELSE ISNULL(Field4,'')    
             END,    
    Field5 = CASE WHEN Field5 IS NOT NULL THEN REPLACE(Field5,',','')    
             ELSE ISNULL(Field5,'')    
             END,    
    Field6 = CASE WHEN Field6 IS NOT NULL THEN REPLACE(Field6,',','')    
             ELSE ISNULL(Field6,'')    
             END,    
    Field7 = CASE WHEN Field7 IS NOT NULL THEN REPLACE(Field7,',','')    
             ELSE ISNULL(Field7,'')    
             END,    
    Field9 = CASE WHEN Field9 IS NOT NULL THEN REPLACE(Field9,',','')    
             ELSE ISNULL(Field9,'')    
             END,    
    Field10 = CASE WHEN Field10 IS NOT NULL THEN REPLACE(Field10,',','')    
             ELSE ISNULL(Field10,'')    
             END,    
    Field11 = CASE WHEN Field11 IS NOT NULL THEN REPLACE(Field11,',','')    
ELSE ISNULL(Field11,'')    
             END,    
    Field12 = CASE WHEN Field12 IS NOT NULL THEN REPLACE(Field12,',','')    
             ELSE ISNULL(Field12,'')    
             END,    
    Field13 = CASE WHEN Field13 IS NOT NULL THEN REPLACE(Field13,',','')    
             ELSE ISNULL(Field13,'')    
             END    
                 
FROM DataIOGenericBSWIFT DI    
WHERE DI.mapJobID = @intJobID    
AND DI.mapRecordType = 'D'    
    

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))         
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
    
/******************************************************************    
    
       Formatting Logic    
       Remove Double Spaces replace NULLs w/empty string    
    
       Field4 = LName    
       Field5 = FName    
       Field6 = MInitial    
       Field7 = SSN    
       Field9 = Adress 1    
       Field10 = Adress 2    
       Field11 = City    
       Field12 = State    
       Field13 = ZipCode    
           
******************************************************************/    
SET @varLogMsg = 'Formatting - Replace Double Spaces with Single Spaces'    
    
UPDATE DI    
SET Field4 = CASE WHEN Field4 LIKE '%  %'THEN REPLACE(Field4,'  ','')    
             ELSE Field4    
             END,    
    Field5 = CASE WHEN Field5 LIKE '%  %' THEN REPLACE(Field5,'  ','')    
             ELSE Field5    
             END,    
    Field6 = CASE WHEN Field6 LIKE '%  %' THEN REPLACE(Field6,'  ','')    
             ELSE Field6    
             END,    
    Field7 = CASE WHEN Field7 LIKE '%  %' THEN REPLACE(Field7,'  ','')    
             ELSE Field7    
             END,    
    Field9 = CASE WHEN Field9 LIKE '%  %' THEN REPLACE(Field9,'  ','')    
             ELSE Field9    
             END,    
    Field10 = CASE WHEN Field10 LIKE '%  %' THEN REPLACE(Field10,'  ','')    
             ELSE Field10    
             END,    
    Field11 = CASE WHEN Field11 LIKE '%  %' THEN REPLACE(Field11,'  ','')    
             ELSE Field11    
             END,    
    Field12 = CASE WHEN Field12 LIKE '%  %' THEN REPLACE(Field12,'  ','')    
             ELSE Field12    
             END,    
    Field13 = CASE WHEN Field13 LIKE '%  %' THEN REPLACE(Field13,'  ','')    
             ELSE Field13    
             END    
                 
FROM DataIOGenericBSWIFT DI    
WHERE DI.mapJobID = @intJobID    
AND DI.mapRecordType = 'D'    
    
    
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))     
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
/******************************************************************    
    
       Formatting Logic    
       Remove Double Spaces replace NULLs w/empty string    
    
       Field4 = LName    
       Field5 = FName    
       Field6 = MInitial    
       Field7 = SSN    
       Field9 = Adress 1    
       Field10 = Adress 2    
       Field11 = City    
       Field12 = State    
       Field13 = ZipCode    
           
******************************************************************/    
SET @varLogMsg = 'Formatting - Replace Double Spaces with Single Spaces'    
    
UPDATE DI    
SET Field4 = LTRIM(RTRIM(Field4)),    
    Field5 = LTRIM(RTRIM(Field5)),    
    Field6 = LTRIM(RTRIM(Field6)),    
    Field7 = LTRIM(RTRIM(Field7)),    
    Field9 = LTRIM(RTRIM(Field9)),    
    Field10 = LTRIM(RTRIM(Field10)),    
    Field11 = LTRIM(RTRIM(Field11)),    
    Field12 = LTRIM(RTRIM(Field12)),    
    Field13 = LTRIM(RTRIM(Field13))    
                 
FROM DataIOGenericBSWIFT DI    
WHERE DI.mapJobID = @intJobID    
AND DI.mapRecordType = 'D'    
    
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))        
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
    
/******************************************************************    
    
       Formatting Logic    
       Remove SSNs starting with 000-00-000*     
                or starting  with 999-99-999*.    
           
    
       Field7 = SSN    
           
******************************************************************/    
SET @varLogMsg = 'Formatting - Remove SSNs starting with 000-00-000* or  99-99-999*'    
    
UPDATE DI    
SET Field7 = ''    
FROM DataIOGenericBSWIFT DI    
WHERE DI.mapJobID = @intJobID    
AND DI.mapRecordType = 'D'    
AND (    
      (Field7 Like '999-99-999%') OR (Field7 Like '000-00-000%')    
    )    
    
    
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg    
    
drop table #PlanIDsToUseWhenErroringEmployeeRecordsWhereAmountFieldsAreBlank    
    
END TRY    
BEGIN CATCH    
    
 --Get the SP Name    
 SELECT @varSPName = OBJECT_NAME(@@PROCID)    
    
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
