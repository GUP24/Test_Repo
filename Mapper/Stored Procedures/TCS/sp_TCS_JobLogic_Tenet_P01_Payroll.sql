CREATE PROCEDURE [STAGE].[sp_TCS_JobLogic_Tenet_P01_Payroll]              
      (                
       @intClientID    as int,                 
       @intJobID      as int,              
       @intSystemID  as int,              
       @intJobRunLogID  as int,              
       @intTestMode    as int,                
       @intAuditMode    as int,                
       @intTrackChanges as int                
      )                
              
              
AS              
BEGIN            
              
/******************************************************************              
Purpose : This Proc will run job-specific logic for the Tenet P01  Payroll File            
              
Inputs  :   @intClientID              
   @intJobID              
   @intSystemID              
   @intJobRunLogID              
   @intTestMode              
   @intAuditMode            
   @intTrackChanges            
            
Returns :   None              
              
Authors : G FINN 17-Jan-2011            
              
History:               
              
Notes:                
              
*******************************************************************/              
              
DECLARE @varMessage VARCHAR(255)              
DECLARE @varSPName VARCHAR(100)              
              
DECLARE @varLogMsg  VARCHAR(500)              
            
DECLARE @dteCurrentDate DATETIME            
DECLARE @dtePayrollBeginDate DATETIME            
DECLARE @dtePayrollEndDate DATETIME            
            
            
/*            
 DECLARE @intClientID  int              
 DECLARE @intJobID   int              
 DECLARE @intSystemID int            
 DECLARE @intJobRunLogID  int              
 DECLARE @intTestMode  int              
 DECLARE @intAuditMode  int              
 DECLARE @intTrackChanges int              
              
 SET  @intClientID  = 22027            
 SET  @intJobID    = 1472            
 SET  @intSystemID  = 3            
 SET  @intJobRunLogID  = -1              
 SET  @intTestMode   = 1              
 SET  @intAuditMode  = 0              
 SET  @intTrackChanges = 1             
 */            
              
BEGIN TRY            
            
   
            
SET @varSPName = 'sp_TCS_JobLogic_Tenet_P01_Payroll'               
            
            
/******************************************************************            
  Get Prior Weekly Pay Period Dates -> Previous Friday - Thurday             
*******************************************************************/            
             
SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'        
     
            
SET @dtePayrollEndDate = dbo.mapGetBusinessDate(10,101)
 
SET @dtePayrollBeginDate = DATEADD(day,-6,@dtePayrollEndDate)        

SET @dtePayrollEndDate = @dtePayrollEndDate + '23:59:59.000'         
            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg             
            
             
/******************************************************************              
  Detail Record Mapping              
*******************************************************************/              
               
SET @varLogMsg = 'Detail Record Mapping';            
            
--Fill 2 CTEs with a list of LTD Claims AND NPPs            
            
WITH LTDClaims (ClaimId,SSN,BenefitBeginDate,BenefitEndDate,EmployeeName) AS            
(            
SELECT DISTINCT            
 CL.ClaimID,            
                            
 REPLACE(MEM.SSN,'-',''),                                              
 ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate))  ,     
 CASE WHEN MAX(CP.PaymentPeriodEndDate) > @dtePayrollEndDate OR MAX(CP.PaymentPeriodEndDate) IS NULL OR CS.ClaimStatusEventCode='OP' THEN '00000000' ELSE REPLACE(CONVERT(varchar(10), MAX(CP.PaymentPeriodEndDate), 110),'-','') END,            
RTRIM(MEM.NameLast) + ', ' + RTRIM(MEM.NameFirst) + ' ' + RTRIM(MEM.NameMiddle)
FROM DataIOClaim CL            
INNER JOIN DataIOClaimStatus CS              
 ON  CL.ClaimID = CS.ClaimID  AND CL.mapJobID = CS.mapJobID  AND CL.mapDirectionFlag = CS.mapDirectionFlag              
INNER JOIN  DataIOLTDClaimCoverage LTD              
 ON  CL.ClaimID = LTD.ClaimID  AND CL.mapJobID = LTD.mapJobID  AND CL.mapDirectionFlag = LTD.mapDirectionFlag              
LEFT JOIN  DataIOClaimPayment CP            
 ON  LTD.ClaimID = CP.ClaimID  AND LTD.mapJobID = CP.mapJobID  AND LTD.mapDirectionFlag = CP.mapDirectionFlag              
INNER JOIN DataIOMember MEM            
 ON  CL.MemberID = MEM.MemberID AND CL.mapJobID = MEM.mapJobID  AND CL.mapDirectionFlag = MEM.mapDirectionFlag              
WHERE            
 CL.mapJobID = @intJobID AND CL.mapDirectionFlag = 0  AND CL.mapErrorCode IS NULL            
AND
(
(CS.ClaimStatusEventCode = 'OP' AND  CS.ClaimStatusTypeCode ='PAYINP') OR
(CS.ClaimStatusEventCode = 'CL' AND  EXISTS (Select TOP 1 * FROM basClaimStatus WHERE ClaimStatusTypeCode='PAYINP' AND ClaimId = CL.ClaimID ))
)
AND            
 ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),LTD.PlanEliminationPeriodEndDate) <=@dtePayrollEndDate            
GROUP BY             
 CL.ClaimID,MEM.SSN,LTD.UserEliminationPeriodEndDate,LTD.PlanEliminationPeriodEndDate,MEM.NameLast,MEM.NameFirst,MEM.NameMiddle,CS.ClaimStatusEventCode           
),            
NonPayablePeriods (ClaimId,BeginDate,EndDate,RowNumber,TotalNumberRows) AS            
(            
SELECT DISTINCT             
 CPD.ClaimId,            
 CPD.BeginDate,     
 CPD.EndDate,        
 ROW_NUMBER() OVER (PARTITION BY CPD.ClaimId order by CPD.BeginDate ASC) AS 'Row Number',            
 (SELECT COUNT(*) FROM DataIOClaimPaymentDetail WHERE ClaimID=CPD.ClaimID AND mapJobID = 1472  AND mapDirectionFlag = 0 AND ComponentCode='NPP')            
              
FROM             
 DataIOClaimPaymentDetail CPD            
INNER JOIN LTDClaims LTD ON LTD.ClaimId = CPD.ClaimID            
            
WHERE            
 CPD.mapJobID = @intJobID  AND CPD.mapDirectionFlag = 0 AND CPD.ComponentCode='NPP'            
)            
            
            
--            
----Insert the Data into the DATAIOGeneric Table            
INSERT INTO  DataIOGeneric             
(            
 mapJobID,            
 mapJobRunLogID,            
 mapDirectionFlag,            
 mapSystemID,            
 mapClientID,            
 mapRecordType,            
 KeyField1,            
 KeyField2,            
 KeyField3,            
 Field1,            
 Field3,            
 Field4,            
 Field5            
)              
SELECT DISTINCT            
 @intJobID,																							 -- mapJobID              
 @intJobRunLogID,																					 -- mapJobRunLogID              
 0,																									 -- mapDirectionFlag              
 @intSystemID,																						 -- mapSystemID              
 @intClientID,																						 -- mapClientID              
 'D',																								 -- mapRecordType              
 LTD.SSN,																							 -- KeyField1              
 LTD.ClaimId,																						 -- KeyField2              
 LTD.BenefitBeginDate,																				 -- KeyField3             
 LTD.SSN,																							 -- Field1            
 LTD.EmployeeName,																					 -- Field3            
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''),									 -- Field4   
 LTD.BenefitEndDate																				     -- Field5              
FROM 
	LTDClaims LTD            
WHERE 
	NOT Exists (SELECT TOP 1 * FROM NonPayablePeriods NPP WHERE  NPP.ClaimID = LTD.ClaimID)

UNION

SELECT DISTINCT            
 @intJobID,																			-- mapJobID              
 @intJobRunLogID,																	-- mapJobRunLogID        
 0,																					-- mapDirectionFlag              
 @intSystemID,																		-- mapSystemID              
 @intClientID,															     		-- mapClientID              
 'D',																				-- mapRecordType              
 LTD.SSN,																			-- KeyField1              
 LTD.ClaimID,																		-- KeyField2    
 LTD.BenefitBeginDate,																-- KeyField3    
 LTD.SSN,																			-- Field1  
 LTD.EmployeeName,																	-- Field3
 REPLACE(CONVERT(varchar(10), LTD.BenefitBeginDate, 110),'-',''),					-- Field4                                     
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','')			-- Field5
            
FROM             
 NonPayablePeriods NPP            
INNER JOIN            
 LTDClaims LTD            
ON             
 LTD.ClaimId = NPP.ClaimID            
WHERE             
 NPP.RowNumber=1            
            
UNION            
            
SELECT DISTINCT            
 @intJobID,																   -- mapJobID              
 @intJobRunLogID,														   -- mapJobRunLogID              
 0,																		   -- mapDirectionFlag              
 @intSystemID,															   -- mapSystemID              
 @intClientID,															   -- mapClientID              
 'D',																	   -- mapRecordType              
 LTD.SSN,																   -- KeyField1              
 LTD.ClaimID,															   -- KeyField2     
 DATEADD(day,1,NPP.EndDate),											   -- KeyField3            
 LTD.SSN,																   -- Field1            
 LTD.EmployeeName,														   -- Field3            
 REPLACE(CONVERT(varchar(10), DATEADD(day,1,NPP.EndDate), 110),'-',''),    -- Field4                 
 LTD.BenefitEndDate														   -- Field5             
            
            
FROM             
 NonPayablePeriods NPP            
INNER JOIN            
 LTDClaims LTD            
ON             
 LTD.ClaimId = NPP.ClaimID            
WHERE             
 NPP.RowNumber=NPP.TotalNumberRows            
            
UNION            
            
SELECT DISTINCT            
 @intJobID,																																					  -- mapJobID              
 @intJobRunLogID,																																			  -- mapJobRunLogID              
 0,																																							  -- mapDirectionFlag              
 @intSystemID,																																				  -- mapSystemID              
 @intClientID,																																				  -- mapClientID              
 'D',																																						  -- mapRecordType              
 LTD.SSN,																																					  -- KeyField1              
 LTD.ClaimID,																																				  -- KeyField2   
(SELECT  DATEADD(day,1,EndDate) FROM NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID),										  -- KeyField3              
 LTD.SSN,																																					  -- Field1            
 LTD.EmployeeName,																																			  -- Field3            
 (SELECT  REPLACE(CONVERT(varchar(10), DATEADD(day,1,EndDate), 110),'-','') FROM NonPayablePeriods WHERE RowNumber = NPP.RowNumber-1 AND ClaimID = NPP.ClaimID),  -- Field4                        -- Field4               
 REPLACE(CONVERT(varchar(10), DATEADD(day,-1,NPP.BeginDate), 110),'-','')																					  -- Field4
                                        
FROM             
 NonPayablePeriods NPP            
INNER JOIN            
 LTDClaims LTD            
ON             
 LTD.ClaimId = NPP.ClaimID            
WHERE             
 NPP.RowNumber <>1    
            
            
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg             
            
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
            
END CATCH            
END

go
dba.stagetodbo
go
