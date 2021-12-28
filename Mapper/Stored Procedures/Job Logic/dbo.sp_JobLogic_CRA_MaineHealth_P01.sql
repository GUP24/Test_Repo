create PROCEDURE stage.[sp_JobLogic_CRA_MaineHealth_P01]    
(    
 @intClientID  as int,    
 @intJobID   as int,    
 @intSystemID  as int,    
 @intJobRunLogID  as int,    
 @intTestMode  as int,    
 @intAuditMode  as int,    
 @intTrackChanges as int    
)    
    
AS    
    
/******************************************************************    
Purpose :    
    
Returns :   None    
    
Authors : Jeremy Gannaway  10/18/2013    
    
History:     
    
			Larry Huse 10/5/15 QC #204465
			Updated ICDCode and ICD Definition fields to use data 
			from DataIOClaimDiagnosis and carICDDiagnosisCodeDescriptions tables.

			Larry Huse 1/9/17 QC 207120 - Added Upper around primary diagnosis code.
Notes:    
    
*******************************************************************/    
    
DECLARE @intError    int    
DECLARE @varMessage    varchar(255)    
DECLARE @varSPName varchar(50)    
DECLARE @varStoredProc   varchar(200)    
DECLARE @varLogMsg    varchar(500)    
DECLARE @vcRegValue VARCHAR(255)    
declare @runDate datetime
declare @BasRunDate datetime
    
/*    
 DECLARE @intClientID  int = 22057    
 DECLARE @intJobID   int = 3157    
 DECLARE @intJobRunLogID  int = -1    
 DECLARE @intTestMode  int = 1    
 DECLARE @intAuditMode  int = 0    
 DECLARE @intTrackChanges int = 0    
 DECLARE @intSystemID int = 0    
     
 EXEC sp_JobLogic_CRA_MaineHealth_P01     
  @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, @intAuditMode, @intTrackChanges    
*/    
    
BEGIN TRY    
    
SET @varSPName = object_name(@@procid)     
    

              
/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
Set @varLogMsg = 'Set Run Date'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'JobRunDate',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                        
Begin                        
 Set @runDate = convert(datetime,Convert (VarChar(8),GetDate(),112))                        
End                        
Else                        
Begin                        
 Set @runDate = Cast (@vcRegValue As DateTime)
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@RunDate,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      

select @BasRunDate = Convert (DateTime, convert(varchar(20),dateadd(dd,-1,@runDate),112))      

select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))


/*************************************************************************    
 Detail Record Mapping - 1    
*************************************************************************/    
    
SET  @varLogMsg = 'Detail Record Mapping - 1'    
    
INSERT INTO DataIOGenericBAS     
(    
  mapJobID    
 ,mapJobRunLogID    
 ,mapDirectionFlag    
 ,mapSystemID    
 ,mapClientID    
 ,mapRecordType    
 ,mapActionCode    
 ,mapErrorCode    
    
 ,KeyField1    
 ,KeyField2    
 ,KeyField3    
 ,Field1    
 ,Field2    
 ,Field3    
 ,Field4    
 ,Field5    
 ,Field6    
 ,Field7    
 ,Field8    
 ,Field9    
 ,Field10    
 ,Field11    
 ,Field12    
 ,Field13    
 ,Field14    
 ,Field15    
 ,Field16    
 ,Field17    
 ,Field18    
 ,Field19    
 ,Field20    
 ,Field21    
 ,Field22    
 ,Field23    
 ,Field24    
 ,Field25    
 ,Field26    
 ,Field27    
 ,Field28    
 ,Field29    
 ,Field30    
 ,Field31    
 ,Field32    
)    
 SELECT DISTINCT     
  @intJobID                  -- mapJobID    
 ,@intJobRunLogID                -- mapJobRunLogID    
 ,0                    -- mapDirectionFlag    
 ,@intSystemID                 -- mapSystemID    
 ,@intClientID                 -- mapClientID    
 ,'D'                   -- mapRecordType    
 ,NULL                   -- mapActionCode    
 ,NULL                   -- mapErrorCode    
    
 ,C.ClaimID                  -- KeyField1    
 ,C.ClaimID                  -- KeyField2    
 ,C.ClaimID                  -- KeyField3    
 ,'D'                   -- Record Type    
 ,IA.DivisionID                 -- Division    
 ,C.ClaimID                  -- Claim    
 ,RTRIM(ME.NameLast)                -- Last name    
 ,RTRIM(ME.NameFirst)               -- First name    
 ,RTRIM(jdc.Field2)               -- EEID    
 ,ME.SSN                   -- SSN    
 ,REPLACE(CONVERT(VARCHAR, ME.BirthDate, 101), '/', '')       -- DOB     
 ,ME.GenderCode                 -- Gender    
 ,CONVERT(INT, DATEDIFF(DD, ME.BirthDate, CLI.DisabilityBeginDate) / 365.25)  -- Age at disability    
 ,CONVERT(INT, DATEDIFF(DD, ME.BirthDate, GETDATE()) / 365.25)     -- Current Age    
 ,RTRIM(CCS.NameLast) + ', ' + RTRIM(CCS.NameFirst)        -- Disability Benefit Specialist    
 ,M.OCICurrentStatus                -- Status    
 ,M.SIStatusReason                -- Status Reason    
 ,NULL                   -- Current status date    
 ,RTRIM(CLI.JobTitleText)              -- Job title    
 ,RTRIM(CLI.WorkLevelCode)              -- Work type    
 ,CLI.OccupationRelatedCode              -- Work related    
 ,REPLACE(CONVERT(VARCHAR, C.ClaimReceiveDate, 101), '/', '')     -- Claim received date    
 ,REPLACE(CONVERT(VARCHAR, CLI.LastWorkDate, 101), '/', '')      -- Date last worked    
 ,REPLACE(CONVERT(VARCHAR, CLI.DisabilityBeginDate, 101), '/', '')    -- Disability date    
 ,RTRIM(upper(CD.PrimaryDiagnosisCode))            -- ICD code    
 ,CDD.DiagnosisCodeDescription                   -- ICD definition    
 ,NULL                   -- Diagnosis category    
 ,NULL                   -- Benefit begin date    
 ,REPLACE(CONVERT(VARCHAR, CLI.DisabilityCertifyEndDate, 101), '/', '')   -- Approved-thru date    
 ,NULL                   -- Maximum duration date    
 ,REPLACE(CONVERT(VARCHAR, CLI.ActualMaternityDeliveryDate, 101), '/', '')  -- Maternity Delivery Date    
 ,REPLACE(CONVERT(VARCHAR, CLI.PartTimeRTWDate, 101), '/', '')     -- PT return to work date    
 ,REPLACE(CONVERT(VARCHAR, CLI.FullTimeRTWDate, 101), '/', '')     -- FT return to work date    
 ,NULL                   -- Non Payable period begin    
 ,NULL                   -- Non Payable period end     
FROM DataIOClaim C    
 INNER JOIN DataIOIndividualAgreement IA    
  ON C.ClaimID = IA.ClaimID    
  AND C.mapJobID = IA.mapJobID    
  and IA.Divisionid != '0950'
  and IA.PayGroupID = '001'  
 INNER JOIN DataIOMember ME    
  ON C.MemberID = ME.MemberID    
  AND C.mapJobID = ME.mapJobID    
 INNER JOIN DataIOClaimantInfo CLI    
  ON C.ClaimID = CLI.ClaimID    
  AND C.mapJobID = CLI.mapJobID    
 INNER JOIN DataIOInsuredClaimInfo ICI    
  ON C.ClaimID = ICI.ClaimID    
  AND C.mapJobID = ICI.mapJobID    
  inner join mapJobDataConfig jdc
	on jdc.mapjobdataconfigdetailid = 341
		and c.mapJobID = jdc.mapJobID
		and c.claimid = convert(int,jdc.Field1)
 INNER JOIN DataIOClaimStatus CS    
  ON C.ClaimID = CS.ClaimID    
  AND C.mapJobID = CS.mapJobID    
	and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
	and CS.EndRowDate >= @BasRunDate
	--and CS.ClaimStatusTypeCode != 'MUERR'
 INNER JOIN carOCIBASClaimStatusMapping M    
  ON M.BASEventCode = CS.ClaimStatusEventCode    
  AND M.BASTypeCode = CS.ClaimStatusTypeCode    
  AND M.BASReasonCode = CS.ClaimStatusReasonCode    
  inner join DataIOClaimDiagnosis CD
	on c.ClaimID = CD.SourceClaimID
	and c.mapJobID = CD.mapJobID
  inner join carICDDiagnosisCodeDescriptions CDD
	on CD.PrimaryDiagnosisCode = CDD.DiagnosisCode
		and CD.PrimaryDiagnosisTypeID = CDD.DiagnosisTypeID
 LEFT JOIN DataIOMember CCS    
  ON C.UserID = CCS.LoginUserName    
  AND C.mapJobID = CCS.mapJobID    
WHERE C.mapJobID = @intJobID    
 AND CCS.LoginUserName IS NOT NULL    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
/*************************************************************************    
 Detail Record Mapping - 2 - Current Status Date    
*************************************************************************/    
    
SET  @varLogMsg = 'Detail Record Mapping - 2 - Current Status Date'    
    
UPDATE D
SET Field15 = REPLACE(CONVERT(VARCHAR, ISNULL(C.ClaimStatusEffectiveDate, C.RowCreateDate), 101),'/','')
FROM DataIOGenericBAS D
      INNER JOIN DataIOClaimStatus C
            ON D.KeyField1 = C.ClaimID
            AND D.mapJobID = C.mapJobID
WHERE D.mapJobID = @intJobID
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
/*************************************************************************    
 Detail Record Mapping - 3 - Diagnosis category    
*************************************************************************/    
    
SET  @varLogMsg = 'Detail Record Mapping - 3 - Diagnosis category'    
    
UPDATE D    
SET Field24 = C.DiagnosticCategory     
FROM DataIOGenericBAS D    
 INNER JOIN carDiagnosticCategoryMap c    
  ON D.Field22 BETWEEN C.BeginCode AND C.EndCode    
WHERE D.mapJobID = @intJobID    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
/*************************************************************************    
 Detail Record Mapping - 4 - Benefit begin date & Maximum duration date    
*************************************************************************/    
    
SET  @varLogMsg = 'Detail Record Mapping - 4 - Benefit begin date & Maximum duration date'    
    
UPDATE D    
SET Field25 = CASE     
     WHEN STD.UserEliminationPeriodEndDate IS NULL     
     THEN REPLACE(CONVERT(VARCHAR, DATEADD(d, 1, STD.PlanEliminationPeriodEndDate), 101),'/','')    
     ELSE REPLACE(CONVERT(VARCHAR, DATEADD(d, 1, STD.UserEliminationPeriodEndDate), 101),'/','')    
    END,    
 Field27 = CASE     
     WHEN STD.UserMaximumDurationDate IS NULL     
     THEN REPLACE(CONVERT(VARCHAR, STD.PlanMaximumDurationDate, 101),'/','')    
     ELSE REPLACE(CONVERT(VARCHAR, STD.UserMaximumDurationDate, 101),'/','')    
    END    
FROM DataIOGenericBAS D    
 INNER JOIN DataIOSTDClaimCoverage STD    
  ON D.KeyField1 = STD.ClaimID    
  AND D.mapJobID = STD.mapJobID    
WHERE D.mapJobID = @intJobID    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
/*************************************************************************    
 Detail Record Mapping - 5 - Non Payable period begin and end dates    
*************************************************************************/    
    
SET  @varLogMsg = 'Detail Record Mapping - 5 - Non Payable period begin and end dates'    
    
UPDATE D    
SET Field31 = REPLACE(CONVERT(VARCHAR, DATEADD(d, 1, CPD.BeginDate), 101),'/',''),    
 Field32 = REPLACE(CONVERT(VARCHAR, DATEADD(d, 1, CPD.EndDate), 101),'/','')    
FROM DataIOGenericBAS D    
 INNER JOIN     
 (    
  SELECT ClaimID, BeginDate, EndDate, ROW_NUMBER() OVER (PARTITION BY ClaimID ORDER BY BeginDate DESC, EndDate DESC) as rn    
  FROM DataIOClaimPaymentDetail    
  WHERE mapJobID = @intJobID    
   AND ComponentCode = 'NPP'    
 ) CPD    
  ON D.KeyField1 = CPD.ClaimID    
WHERE D.mapJobID = @intJobID    
 AND CPD.rn = 1    
     
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
END TRY    
    
BEGIN CATCH    
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)  
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()    
    
 /*************************************************************************    
  Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0    
    
 RAISERROR(@varMessage, 16, 1)    
END CATCH;    
go
dba.stagetodbo
