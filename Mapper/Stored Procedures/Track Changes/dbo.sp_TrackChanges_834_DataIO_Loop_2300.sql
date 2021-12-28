CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_Loop_2300  
      (  
      @intClientID  as int,  
      @intJobID    as int,  
      @intJobRunLogID  as int,  
      @intTestMode   as int  
      )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This procedure will perform track changes for Loop 2300 from current data & archived data  
  
Inputs  :   ClientID  
   JobID  
   JobRunLogID  
   TestMode  
    
Returns :   None  
  
Authors : Bobby Viall   10/13/2010  
  
History : Bobby Viall   09/27/2011  
     - Tightened the joins by adding OptionBAFFCode  
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @varStoredProc varchar(200)  
DECLARE @varLogMsg  varchar(500)  
  
DECLARE @intSegmentID int  
DECLARE @varHideNewTermsOnAI  varchar(50)  
  
-- HD Segment (247) - Health Coverage  
SET @varLogMsg = 'HD Segment (247) - Health Coverage'  
  
SET @intSegmentID = 247  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,  
              @intJobRunLogID  = @intJobRunLogID,    
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
-- DTP Segment (248) - Health Coverage Dates  
SET @varLogMsg = 'DTP Segment (248) - Health Coverage Dates'  
  
SET @intSegmentID = 248  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = '  AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0,  
              @intAddBackAll  = 1  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
-- AMT Segment (249) - Health Coverage Policy  
SET @varLogMsg = 'AMT Segment (249) - Health Coverage Policy'  
  
SET @intSegmentID = 249  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
--REF Segment (250) - Health Coverage Policy Number  
SET @varLogMsg = 'REF Segment (250) - Health Coverage Policy Number'  
  
SET @intSegmentID = 250  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
-- IDC Segment (251) - Identification Card  
SET @varLogMsg = 'IDC Segment (251) - Identification Card'  
  
SET @intSegmentID = 251  
EXEC sp_Change_Mark_New_Records_834_DataIO_For_Segment @intClientID   = @intClientID,  
              @intJobID    = @intJobID,   
              @intJobRunLogID  = @intJobRunLogID,   
              @intSegmentID   = @intSegmentID,   
              @vcAdditionalClause = ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') AND ISNULL(A.[OptionBAFFCode],'''') = ISNULL(B.[OptionBAFFCode],'''') ',  
              @intDetectChange = 2,  
              @intAddBackTerm  = 2,   
              @intAddBackChange  = 0  
              
EXEC sp_TrackChanges_834_DataIO_IncludeRequiredStatements @intJobID     = @intJobID,   
               @intSourceSegmentID  = @intSegmentID,   
               @intRequiredSegmentID = DEFAULT  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
/***********************************************************************************************  
 Hide new terms when the AdditionalInformation field is not null  
***********************************************************************************************/  
SET @varLogMsg = 'Registry Key: HideNewTermsOnAI'  
  
 EXEC sp_mapGetDBRegValue  @intClientID,   
         @intJobID,   
         'HideNewTermsOnAI',     
         @varHideNewTermsOnAI OUTPUT  
  
 IF @@ERROR != 0   
  BEGIN  
   SET @intError = 1  
   GOTO ERRORHANDLER  
  END  
    
       
 -- Error Whole Transactions where mapActionCode = 'N' and 349 has an EndDate  
 SET @varLogMsg = 'Error DTP records for new terms'  
  
 IF(ISNULL(@varHideNewTermsOnAI,'') = '')  
  BEGIN       
   UPDATE DO  
   SET  IncludeInFile    = 199  
   FROM DataIO834DTP DO  
   WHERE mapJobID     = @intJobID  
    AND DTP01_Date_Time_Qualifier = '349'  
    AND DTP03_Date_Time_Period  IS NOT NULL  
    AND mapActionCode    = 'N'  
  END  
 ELSE  
  BEGIN  
   UPDATE DO  
   SET  IncludeInFile    = 199  
   FROM DataIO834DTP DO  
   WHERE mapJobID     = @intJobID  
    AND DTP01_Date_Time_Qualifier = '349'  
    AND DTP03_Date_Time_Period  IS NOT NULL  
    AND mapActionCode    = 'N'  
    AND AdditionalInformation  = @varHideNewTermsOnAI  
  END  
  
 IF @@ERROR != 0   
  BEGIN  
   SET @intError = 1  
   GOTO ERRORHANDLER  
  END  
  
  
 SET @varLogMsg = 'Error INS records for new terms'  
  
 UPDATE  DOINS  
 SET  IncludeInFile   = DODTP.IncludeInFile  
 FROM DataIO834DTP DODTP  
 INNER JOIN DataIO834INS DOINS  
  ON DODTP.mapJobID   = DOINS.mapJobID  
  AND DODTP.MemberID   = DOINS.MemberID  
  AND DODTP.OptionBAFFCode = DOINS.OptionBAFFCode  
 WHERE DODTP.mapJobID   = @intJobID  
  AND DODTP.IncludeInFile  = 199  
  
 IF @@ERROR != 0   
  BEGIN  
   SET @intError = 1  
   GOTO ERRORHANDLER  
  END  
  
  
 -- Error out all the records for this member in the INS Loop  
 SET @varLogMsg = 'Error remaining records for new terms'  
  
 EXEC sp_834_DataIO_ChangeIncludeInFileFlag @intClientID,  
            @intJobID,  
            'DataIO834INS',  
            199  --This will delete all records to 199 which match  
  
 IF @@ERROR != 0   
  BEGIN  
   SET @intError = 1  
   GOTO ERRORHANDLER  
  END  
  
  
/****************************  
 Update the Term Date  
****************************/  
-- Update the 349 Date 1 day less than the CoverageBeginDate  
SET @varLogMsg = 'Update the 349 Date 1 day less than the CoverageBeginDate'  
  
UPDATE  DODTP  
SET  [DTP03_Date_Time_Period]   = DATEADD(day, -1, PC.[CoverageBeginDate])  
FROM DataIO834DTP DODTP  
INNER JOIN DataIOMemberCoverage PC  
 ON  DODTP.[mapJobID]      = PC.[mapJobID]  
 AND DODTP.[MemberID]      = PC.[MemberID]  
 AND DODTP.[mapDirectionFlag]    = PC.[mapDirectionFlag]  
 AND DODTP.[ProductBAFFCode]    = PC.[BenefitID]  
 AND DODTP.[OptionBAFFCode]     = PC.[PlanID]  
WHERE DODTP.[mapJobID]     = @intJobID  
 AND DODTP.[mapDirectionFlag]   = 0  
 AND DODTP.[DTP03_Date_Time_Period]  IS NULL  
 AND DODTP.[mapActionCode]    LIKE 'T%'  
 AND DODTP.[DTP01_Date_Time_Qualifier] = '349'  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
-- Dependents are taken care of in the preceding statement, so we do not need this statement  
/*  
UPDATE  DODTP  
SET  [DTP03_Date_Time_Period]   = ISNULL(DC.[CoverageEndDate], DATEADD(day, -1, DC.[CoverageBeginDate]))  
FROM DataIO834DTP DODTP  
INNER JOIN DataIOSingleBAFFDependents DE  
 ON  DE.[mapJobID]      = DODTP.[mapJobID]  
 AND DE.[MemberID]       = DODTP.[MemberID]  
INNER JOIN DataIOSingleBAFFEmployees P  
 ON  P.[mapJobID]       = DE.[mapJobID]  
 AND P.[PersonsID]       = DE.[PersonsID]  
INNER JOIN DataIOSingleBAFFEmployeeCoverage PC  
 ON  PC.[mapJobID]       = P.[mapJobID]  
 AND PC.[PersonsID]       = P.[PersonsID]  
INNER JOIN DataIOSingleBAFFDependentCoverage DC  
 ON  DC.[mapJobID]      = DE.[mapJobID]  
 AND DC.[DependentsID]     = DE.[DependentsID]  
 AND DC.[BenefitID]      = PC.[BenefitID]  
 AND DODTP.[ProductBAFFCode]    = PC.[BenefitID]  
WHERE DODTP.[mapJobID]     = @intJobID  
 AND DODTP.[DTP03_Date_Time_Period]  IS NULL  
 AND DODTP.[mapActionCode]    LIKE 'T%'  
 AND DODTP.[DTP01_Date_Time_Qualifier] = '349'  
*/   
  
  
  
-- Set DTP*349 = DTP*348 if (DTP*349 < DTP*348) OR (DTP*349 is NULL)  
SET @varLogMsg = 'Set DTP*349 = DTP*348 if (DTP*349 < DTP*348) OR (DTP*349 is NULL)'  
  
UPDATE  DTP349  
SET  [DTP03_Date_Time_Period]   = DTP348.[DTP03_Date_Time_Period]  
FROM DataIO834DTP DTP349  
JOIN  DataIO834DTP DTP348   
 ON DTP348.[mapJobID]     = DTP349.[mapJobID]   
 AND DTP348.[MemberID]     = DTP349.[MemberID]  
 AND ISNULL(DTP348.[OptionBAFFCode],'') = ISNULL(DTP349.[OptionBAFFCode],'')  
WHERE DTP348.[mapJobID]     = @intJobID  
 AND ( DTP349.[DTP03_Date_Time_Period]      IS NULL  
  OR CAST(DTP349.[DTP03_Date_Time_Period] as datetime) < CAST(DTP348.[DTP03_Date_Time_Period] as datetime) )  
 AND DTP348.[DTP01_Date_Time_Qualifier] = '348'  
 AND DTP349.[DTP01_Date_Time_Qualifier] = '349'  
 AND DTP349.[IncludeInFile]    = 1  
 AND DTP348.[mapActionCode]    LIKE 'T%'  
 AND DTP349.[mapActionCode]    LIKE 'T%'  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
-- same as above, but use DTP*303 instead of DTP*348  
SET @varLogMsg = 'Set DTP*349 = DTP*303 if (DTP*349 < DTP*303) OR (DTP*349 is NULL)'  
  
UPDATE  DTP349  
SET  [DTP03_Date_Time_Period]   = DTP303.[DTP03_Date_Time_Period]  
FROM DataIO834DTP DTP349  
JOIN  DataIO834DTP DTP303   
 ON DTP303.[mapJobID]     = DTP349.[mapJobID]   
 AND DTP303.[MemberID]     = DTP349.[MemberID]   
 AND ISNULL(DTP303.[OptionBAFFCode],'') = ISNULL(DTP349.[OptionBAFFCode],'')  
WHERE DTP303.[mapJobID]     = @intJobID  
 AND ( DTP349.[DTP03_Date_Time_Period]      IS NULL  
  OR CAST(DTP349.[DTP03_Date_Time_Period] as datetime) < CAST(DTP303.[DTP03_Date_Time_Period] as datetime) )  
 AND DTP303.[DTP01_Date_Time_Qualifier] = '303'  
 AND DTP349.[DTP01_Date_Time_Qualifier] = '349'  
 AND DTP349.[IncludeInFile]    = 1  
 AND DTP303.[mapActionCode]    LIKE 'T%'  
 AND DTP349.[mapActionCode]    LIKE 'T%'  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
  
/***************************************************************************************************************************************************************  
 If NextYear Mode and coverage dropped for dependents and tracking changes against CY archive, use ProductPlanStartDate - 1 instead of CoverageBeginDate  
***************************************************************************************************************************************************************/  
/*  
DECLARE @intNextYearMode  int  
  
SELECT  @intNextYearMode = NextYearMode  
FROM  mapJobsPrefs  
WHERE  mapJobID   = @intJobID  
  
IF(ISNULL(@intNextYearMode,'') = '1')  
BEGIN  
-- If NY mode and coverage termed,   
 UPDATE  DTP349  
 SET  [DTP03_Date_Time_Period]   = DATEADD(day, -1, PROD.[ProductPlanStartDate])  
 FROM DataIO834DTP DTP349  
 INNER JOIN ArchiveDataIO834DTP ADTP349  
  ON DTP349.mapJobID      = ADTP349.mapJobID   
  AND DTP349.MemberID      = ADTP349.MemberID   
  AND DTP349.DTP01_Date_Time_Qualifier = ADTP349.DTP01_Date_Time_Qualifier  
  AND DTP349.ProductBAFFCode    = ADTP349.ProductBAFFCode  
 INNER JOIN mapJobsLog JL -- use the mapjoblog to determine status of prior run  
  ON ADTP349.mapJobID     = JL.mapJobID  
  AND ADTP349.mapJobRunLogID    = JL.mapJobRunLogID  
  AND JL.mapFunctionsID     = 36 -- Pick one record Ex. Data Processor  
  AND IsNull(JL.NextYearMode,'0')   = 0  
 INNER JOIN camProducts AS PROD  
  ON  PROD.[ClientID]      = DTP349.[mapClientID]  
  AND PROD.[ClientKey]      = DTP349.[ProductBAFFCode]  
 WHERE DTP349.[mapJobID]     = @intJobID  
  AND DTP349.DTP01_Date_Time_Qualifier = '349'  
  AND DTP349.[DTP03_Date_Time_Period]  IS NOT NULL  
  AND DTP349.IncludeInFile    = 1  
  AND DTP349.IsSubscriber     = 0  
  AND DTP349.[mapActionCode]    LIKE 'T%'  
END  
*/  
  
  
/***********************************************************************************************  
 Check for registry key "HD01Always030 = 1" to NOT populate HD01 code to '024'  
***********************************************************************************************/  
SET @varLogMsg = 'Registry Key: HD01Always030'  
  
 DECLARE @intHD01Override INT  
  
 EXEC sp_mapGetDBRegValue  @intClientID,   
         @intJobID,   
         'HD01Always030',     
         @intHD01Override OUTPUT  
  
 IF @@ERROR != 0   
  BEGIN  
   SET @intError = 1  
   GOTO ERRORHANDLER  
  END  
    
  
 IF (isnull(@intHD01Override, 0) = 1)  
  BEGIN  
   SET @varLogMsg = 'Update: HD01_Maintenance_Type_Code = 030'  
     
   UPDATE  HD  
   SET  HD01_Maintenance_Type_Code = '030'  
   FROM DataIO834HD HD  
   WHERE  HD.mapJobID     = @intJobID  
  END  
 ELSE  
  BEGIN  
   -- Change HD01 code to '024' (Cancel/Term) if the DTP*349 date is not null  
   SET @varLogMsg = 'Update: HD01_Maintenance_Type_Code = 024'  
     
   UPDATE  HD  
   SET  HD01_Maintenance_Type_Code        = '024'  
   FROM DataIO834HD HD  
   INNER JOIN DataIO834DTP DTP   
    ON HD.mapJobID            = DTP.mapJobID  
    AND HD.MemberID            = DTP.MemberID  
    AND dbo.DataIOParentDMTableID(DTP.mapDMTableID, DEFAULT) = HD.mapDMTableID  
    AND HD.ProductBAFFCode          = DTP.ProductBAFFCode  
    AND HD.OptionBAFFCode          = DTP.OptionBAFFCode  
   WHERE  HD.mapJobID            = @intJobID  
    AND DTP01_Date_Time_Qualifier        = '349'  
    AND DTP03_Date_Time_Period         IS NOT NULL  
  END  
  
 IF @@ERROR != 0   
  BEGIN  
   SET @intError = 1  
   GOTO ERRORHANDLER  
  END  
  
/***********************************************************************************************  
 If all HD loops are termed, set INS03 = 024 and INS04 = 07, but only if this is a   
 change-only file OR there is an override key that says to do it anyway.  
***********************************************************************************************/  
SET @varLogMsg = 'Registry Key: UpdateINS03To024ForTerms'  
  
 DECLARE @intAuditMode  int,  
   @intINS03Override int  
  
 SELECT @intAuditMode = AuditMode   
 FROM mapJobsPrefs   
 WHERE mapJobsID  = @intJobID  
  
 EXEC sp_mapGetDBRegValue  @intClientID,   
         @intJobID,   
         'UpdateINS03To024ForTerms',     
         @intINS03Override OUTPUT  
  
  
 IF (IsNull(@intINS03Override, 0) = 1) OR (IsNull(@intAuditMode, 0) = 0)  
  UPDATE  DataIO834INS  
  SET  INS03_Maintenance_Type_Code = '024',  
    INS04_Maintain_Reason_Code = '07'  
  FROM DataIO834INS   
  WHERE mapJobID     = @intJobID  
   AND mapJobRunLogID    = @intJobRunLogID  
   AND ( MemberID NOT IN ( SELECT MemberID   
          FROM   DataIO834HD   
          WHERE  HD01_Maintenance_Type_Code IN ('030','001','002','021','025','026','032')  
           AND mapJobID     = @intJobID  
           AND mapJobRunLogID    = @intJobRunLogID )  
    AND MemberID IN  ( SELECT MemberID   
          FROM   DataIO834HD   
          WHERE  HD01_Maintenance_Type_Code = '024'  
           AND mapJobID     = @intJobID  
           AND mapJobRunLogID    = @intJobRunLogID ) )  
  
 IF @@ERROR != 0   
  BEGIN  
   SET @intError = 1  
   GOTO ERRORHANDLER  
  END  
  
  
/*** Make sure the DTP Items in the 2000 Loop are correct ***/  
SET @varLogMsg = 'Make sure the DTP Items in the 2000 Loop are correct'  
  
UPDATE DO  
SET  IncludeInFile   = 99  
FROM DataIO834DTP DO  
WHERE mapJobID    = @intJobID  
 AND mapSegmentID   = 248  
 AND DTP03_Date_Time_Period IS NULL  
  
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
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
