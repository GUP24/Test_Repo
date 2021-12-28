create procedure stage.sp_DataIO_ESO_JobLogic_bSwift_NISD_S10_Port_Convert  
        (    
          @intClientID  int,     
          @intJobID   int,    
          @intJobRunLogID  int,    
          @intTestMode  int,    
          @intAuditMode  int,    
          @intTrackChanges int    
        )    
  
  
AS  
  
  
/******************************************************************  
Purpose : This proc will run Job ESO job logic for the Northside S10 Port/Convert file  
  
Inputs  :   ClientID  
   JobID  
   JobRunLogID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Bobby Viall    06/14/2011  
  
History :   

		Larry Huse 11/30/15 - QC #204728 - Replaced benefit id codes with new values.
		Scott Powell 11/13/17 - Task0195639 - update Child and Spouse planids 
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(200)  
  
DECLARE @varParamList   varchar(200)  
DECLARE @varLog     varchar(255)  
DECLARE @varInterfaceSPName  varchar(50)  
DECLARE @varLogComment   varchar(255)  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_DataIO_ESO_JobLogic_bSwift_NISD_S10_Port_Convert'  
  
  
/*************************************************************************  
  Field V,  Master Field #30 - Employee Basic Life Volume  
  Field X,    Master Field #46 - Employee Basic AD&D Volume  
  Field AD,  Master Field #32 - Employee Basic Life Eff date  
  Field AF,  Master Field #33 - Employee Basic Life Loss of Coverage date  
*************************************************************************/  
SET @varLogMsg = 'Employee Basic Life + AD&D Volume & Effective Date'  
  
UPDATE DO  
SET  [EmployeeBasicLIFECoverage]    = CASE   
              WHEN MC.[PlanID] = '68758' THEN '5000'   
              WHEN MC.[PlanID] = '68790' THEN '50000'  
              WHEN MC.[PlanID] = '69111' THEN '80000'  
             END,  
  [EmployeeBasicADDCoverage]     = CASE   
              WHEN MC.[PlanID] = '68758' THEN '5000'   
              WHEN MC.[PlanID] = '68790' THEN '50000'  
              WHEN MC.[PlanID] = '69111' THEN '80000'  
             END,  
  [EmployeeBasicLIFEEffectiveDate]  = MC.[CoverageBeginDate],  
  [EmployeeBasicLIFELossofCoverageDate] = ISNULL(MC.[CoverageEndDate],DO.[TerminationDate])  
FROM DataIOESO AS DO  
INNER JOIN DataIOMemberCoverage MC  
 ON  MC.[mapJobID]     = DO.[mapJobID]  
 AND MC.[mapClientID]   = DO.[mapClientID]  
 AND MC.[MemberID]    = DO.[MemberID]  
 AND MC.[mapDirectionFlag]  = 0  
 AND MC.[PendingCoverageFlag] = 0  
 AND MC.[PlanID]     IN ('68758','68790','69111')  
WHERE DO.[mapJobID]  = @intJobID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
    
   
/*************************************************************************  
  Field W,  Master Field #38 - Employee Supp Life  
  Field Y,  Master Field #53 - Employee Vol AD&D  
*************************************************************************/  
SET @varLogMsg = 'Employee Supp Life & Vol AD&D Volume'  
  
UPDATE DO  
SET  [EmployeeVolLIFECurrentElection]  = ISNULL(MC.[CoverageAmount1],'0'),  
  [EmployeeVolADDCurrentElection]  = ISNULL(MC.[CoverageAmount1],'0')  
FROM DataIOESO AS DO  
INNER JOIN DataIOMemberCoverage MC  
 ON  MC.[mapJobID]     = DO.[mapJobID]  
 AND MC.[mapClientID]   = DO.[mapClientID]  
 AND MC.[MemberID]    = DO.[MemberID]  
 AND MC.[mapDirectionFlag]  = 0  
 AND MC.[PendingCoverageFlag] = 0  
 AND MC.[PlanID]     = '68791'  
  --INNER JOIN PersonCoverage66 AS PC  
  -- ON PC.[mapJobID]    = DO.[mapJobID]  
  -- AND PC.[MemberID]    = DO.[MemberID]  
  --INNER JOIN camProducts   AS PROD   
  -- ON PROD.[ClientID]   = PC.[ClientID]  
  -- AND PROD.[ProductsID]   = PC.[ProductsID]  
  -- AND PROD.[EmployerKey]   = '14'  
  --INNER JOIN camOptions  AS OPT  
  -- ON OPT.[ClientID]   = PC.[ClientID]  
  -- AND OPT.[ProductsID]   = PC.[ProductsID]  
  -- AND OPT.[OptionsID]    = PC.[OptionsID]  
WHERE DO.[mapJobID]  = @intJobID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
   
/*************************************************************************  
  Field Z, Master Field #91 - Spouse Supp Life  
*************************************************************************/  
SET @varLogMsg = 'Spouse Supp Life Volume'  
  
UPDATE DO  
SET  [SpouseVolLIFECurrentElection]  = ISNULL(MC.[CoverageAmount1],'0')  
FROM DataIOESO AS DO  
INNER JOIN DataIOMemberCoverage MC  
 ON  MC.[mapJobID]     = DO.[mapJobID]  
 AND MC.[mapClientID]   = DO.[mapClientID]  
 AND MC.[MemberID]    = DO.[MemberID]  
 AND MC.[mapDirectionFlag]  = 0  
 AND MC.[PendingCoverageFlag] = 0    
 AND MC.[PlanID]     = '218074'
  --INNER JOIN PersonCoverage66 AS PC  
  -- ON PC.[mapJobID]    = DO.[mapJobID]  
  -- AND PC.[MemberID]    = DO.[MemberID]  
  --INNER JOIN camProducts   AS PROD   
  -- ON PROD.[ClientID]   = PC.[ClientID]  
  -- AND PROD.[ProductsID]   = PC.[ProductsID]  
  -- AND PROD.[EmployerKey]   = '16'  
  --INNER JOIN camOptions  AS OPT  
  -- ON OPT.[ClientID]   = PC.[ClientID]  
  -- AND OPT.[ProductsID]   = PC.[ProductsID]  
  -- AND OPT.[OptionsID]    = PC.[OptionsID]  
WHERE DO.[mapJobID]  = @intJobID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
/*************************************************************************  
  Field AA, Master Field #101 - Child Supp Life  
*************************************************************************/  
SET @varLogMsg = 'Child Supp Life Volume'  
  
UPDATE DO  
SET  [ChildVolLIFECurrentElection]  = ISNULL(MC.[CoverageAmount1],'0')  
FROM DataIOESO AS DO  
INNER JOIN DataIOMemberCoverage MC  
 ON  MC.[mapJobID]     = DO.[mapJobID]  
 AND MC.[mapClientID]   = DO.[mapClientID]  
 AND MC.[MemberID]    = DO.[MemberID]  
 AND MC.[mapDirectionFlag]  = 0  
 AND MC.[PendingCoverageFlag] = 0  
 AND MC.[PlanID]     = '218073'  
  --INNER JOIN PersonCoverage66 AS PC  
  -- ON PC.[mapJobID]    = DO.[mapJobID]  
  -- AND PC.[MemberID]    = DO.[MemberID]  
  --INNER JOIN camProducts   AS PROD   
  -- ON PROD.[ClientID]   = PC.[ClientID]  
  -- AND PROD.[ProductsID]   = PC.[ProductsID]  
  -- AND PROD.[EmployerKey]   = '18'  
  --INNER JOIN camOptions  AS OPT  
  -- ON OPT.[ClientID]   = PC.[ClientID]  
  -- AND OPT.[ProductsID]   = PC.[ProductsID]  
  -- AND OPT.[OptionsID]    = PC.[OptionsID]  
WHERE DO.[mapJobID]  = @intJobID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
    
   
/*************************************************************************  
  Field AB,  Master Field #112  - LTD Current Percentage  
  Field AC,  Master Field #113  - LTD Current Benefit  
  Field AE,  Master Field #85  - LTD Effective Date  
*************************************************************************/  
SET @varLogMsg = 'Employee LTD Current Benefit & Effective Date'  
  
UPDATE DO  
--SET  [MiscField1]      = '66.6667',  
--  [MiscField2]       = ISNULL(MC.[CoverageAmount1],'0'),  
--  [EmployeeVolLTDEffectiveDate]  = MC.[CoverageBeginDate]  
SET  [MiscField1]      = NULL,  
  [MiscField2]       = NULL,  
  [EmployeeVolLTDEffectiveDate]  = NULL  
FROM DataIOESO AS DO  
INNER JOIN DataIOMemberCoverage MC  
 ON  MC.[mapJobID]     = DO.[mapJobID]  
 AND MC.[mapClientID]   = DO.[mapClientID]  
 AND MC.[MemberID]    = DO.[MemberID]  
 AND MC.[mapDirectionFlag]  = 0  
 AND MC.[PendingCoverageFlag] = 0  
 
 -- LSH 11/30/15 QC #204728
 AND MC.[PlanID]     IN ('167087','167088','167096','167101','167103')  
-- AND MC.[PlanID]     IN ('69051','69052','69053','69054','69055','69056','69057','69058','69059','69060','69062','69063')  
  
  --INNER JOIN PersonCoverage66 AS PC  
  -- ON PC.[mapJobID]    = DO.[mapJobID]  
  -- AND PC.[MemberID]    = DO.[MemberID]  
  --INNER JOIN camProducts   AS PROD   
  -- ON PROD.[ClientID]   = PC.[ClientID]  
  -- AND PROD.[ProductsID]   = PC.[ProductsID]  
  -- AND PROD.[EmployerKey]   = '55'  
  --INNER JOIN camOptions  AS OPT  
  -- ON OPT.[ClientID]   = PC.[ClientID]  
  -- AND OPT.[ProductsID]   = PC.[ProductsID]  
  -- AND OPT.[OptionsID]    = PC.[OptionsID]  
WHERE DO.[mapJobID]  = @intJobID  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
   
      
   
SET NOCOUNT OFF  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 10 THEN 'Error at ' + @varLogMsg  
   ELSE 'General Error at #' + Cast(@intError as varchar)  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
