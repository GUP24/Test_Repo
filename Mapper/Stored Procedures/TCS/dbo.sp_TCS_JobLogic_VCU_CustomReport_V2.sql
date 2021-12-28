CREATE PROCEDURE stage.sp_TCS_JobLogic_VCU_CustomReport_V2                                                                        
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
                                                                        
/******************************************************************                                                                        
Purpose : This Proc will run job-specific logic for the VCU Custom STD/FML Report                                                                     
                                                                        
                                                                           
Returns :   None                                                                        
                                                                        
Authors : P Killalea 06/April/2012                                                                       
                                                                        
History:  P Killalea 22/June/2012        
   Added File Create Date to Field46 for STD/LTD data and Field47 for FMLA data as per business request                                                                                 

Larry Huse #206270 - Added performance tweaks to the 'Add the FML Records' section.
I removed the sub-queries and replaced them with temporary tables that were populated
immediately prior to the main query.       


          Richard W Collins   QC #206720.2        
          Modified SQL to improve performance issues with this SP were not 
          identified as poor performing in previous update.
          
          QC #206720.2.1
            Removed Table Variables and replaced with Temp Tables as these are 
            faster in performance on larger data sets
          
          QC #206720.2.2
             Field8 & KeyField3  - Update Zip, Keyfield3 
             removed from main select to seperate update
             for performance reasons     
          
          QC #206720.2.3
	    
	     Field45 - Update Lost Days
	     removed from main select to seperate update
	     for performance reasons                   
	     DaysAbsentQuantities Updates                   
	  
	     -- Updated Change Comments 8/25/16 in TFS
          
Notes:                                                                          
                                                                      
Example: EXECUTE [sp_TCS_JobLogic_VCU_CustomReport_V2]   22032 ,2032  ,3  ,-1  ,0  ,0  ,1                                                                      
*******************************************************************/                                                                        
                                                                        
DECLARE @intError    int                                                                        
DECLARE @varMessage    varchar(255)                                                                        
DECLARE @varSPName    varchar(50)                                                                        
                                 
DECLARE @varStoredProc   varchar(200)                                                                        
DECLARE @varLogMsg    varchar(500)                                                                        
                                                                        
                                                                                     
DECLARE @vcRegValue VARCHAR(255)                                                                           
                                                            
DECLARE @iRowCount as int = 0

/*                     
 DECLARE @intClientID  int                   
 DECLARE @intJobID   int                                                                        
 DECLARE @intJobRunLogID  int                                                                      
 DECLARE @intTestMode  int                                            
 DECLARE @intAuditMode  int                                                                        
 DECLARE @intTrackChanges int                                                                        
                                 
 SET  @intClientID  = 22032                                                                     
 SET  @intJobID    = 2032                                                                
 SET  @intJobRunLogID  = -1                                                                        
 SET  @intTestMode   = 1                                                                        
 SET  @intAuditMode  = 0                                   
 SET  @intTrackChanges = 0                                                                        
*/                                                                        
                                                                
BEGIN TRY                                                                        

Set @varSPName = OBJECT_NAME(@@PROCID)   



                                                                      
                                                                                                                     
                                                                                      
/******************************************************************                                                                                    
  Create Temp table for STD/LTD Claims                                                                                
*******************************************************************/                                   

CREATE TABLE #ClaimList                                                         
--DECLARE @ClaimList as TABLE     --QC #206720.2.1                                           
(                                
                                            
ClaimID INT,                                   
BenefitType Varchar(10),                                             
BenefitBeginDate DATETIME ,                      
PlanEarningsAmount DECIMAL(12,2)                                    
)                                                
                                                 
 INSERT INTO #ClaimList                                                
 SELECT DISTINCT                                                                      
 ClaimID,                                
 'LTD',                                                     
 DATEADD(DAY,1,ISNULL(UserEliminationPeriodEndDate, PlanEliminationPeriodEndDate)) ,                      
 CASE                       
 WHEN EarningsFrequencyModeCode = 'MO' THEN ((PlanEarningsAmount*12)/52)                                        
    ELSE PlanEarningsAmount                      
 END                                    
FROM DataIOLTDClaimCoverage                                   
                                  
WHERE mapJobID = @intJobID                                  
                                                                         
UNION                                
SELECT DISTINCT                                                                      
 ClaimID,                                
 'STD',                                
 DATEADD(DAY,1,ISNULL(UserEliminationPeriodEndDate, PlanEliminationPeriodEndDate)),       
 CASE                       
 WHEN EarningsFrequencyModeCode = 'MO' THEN ((PlanEarningsAmount*12)/52)                                        
    ELSE PlanEarningsAmount        
 END                                                            
FROM DataIOSTDClaimCoverage                                                                        
                      
WHERE mapJobID = @intJobID               

CREATE NONCLUSTERED INDEX [IDX_CL]
ON [dbo].#ClaimList (ClaimID)                 
                      
/******************************************************************                                                                       
  Create Temp table for Claim Payment List                      
*******************************************************************/                       
                      
--DECLARE @ClaimPaymentList as TABLE        --QC #206720.2.1
CREATE TABLE #ClaimPaymentList
(                                                
                                           
ClaimID INT,                        
ClaimPaymentId INT,                                 
PaymentType VARCHAR(10)                                      
)                                                
                       
INSERT INTO #ClaimPaymentList                                            
                            
SELECT DISTINCT                                                                      
      CL.ClaimID,                      
      CPS.ClaimPaymentID,                      
      'Payment'                      
FROM #ClaimList CL                      
INNER JOIN                                            
DataIOClaimPaymentStatus CPS   ON CPS.ClaimID = CL.ClaimID AND CPS.mapJobID = @intJobID                                    
AND CPS.ClaimPaymentStatusCode NOT IN ('RCOM','FCOM')                                     
                      
UNION                      
SELECT DISTINCT                                                                      
      CL.ClaimID,                      
      CPS.ClaimPaymentID,                      
      'OffSet'                      
FROM #ClaimList CL                      
INNER JOIN                                            
DataIOClaimPaymentStatus CPS   ON CPS.ClaimID = CL.ClaimID AND CPS.mapJobID = @intJobID                                    
AND CPS.ClaimPaymentStatusCode  IN ('SCOM','FCOM')                                     
  
       
CREATE NONCLUSTERED INDEX [IDX_CPL]
ON [dbo].#ClaimPaymentList (ClaimID) 
     


    
CREATE TABLE #ClaimPayments                     
--DECLARE @ClaimPayments as TABLE     --QC #206720.2.1                                             
(                                                
                                            
ClaimID INT,                        
PaidAmount DECIMAL(18,2),                                     
OffSetAmount DECIMAL(18,2)                      
)                                                
                       
INSERT INTO #ClaimPayments                                                
      SELECT DISTINCT                                                                      
      CPL.ClaimID,                      
      SUM(ISNULL(CP1.ClaimPaymentAmount, 0)),                      
      SUM(ABS(ISNULL(CP2.ClaimPaymentAmount, 0)))                      
FROM #ClaimPaymentList CPL                      
LEFT JOIN                  
DataIOClaimPayment CP1   ON CP1.ClaimID = CPL.ClaimID AND CP1.ClaimPaymentID=CPL.ClaimPaymentId AND CP1.mapJobID = @intJobID    AND CPL.PaymentType='Payment'                                
LEFT JOIN                                            
DataIOClaimPayment CP2   ON CP2.ClaimID = CPL.ClaimID AND CP2.ClaimPaymentID=CPL.ClaimPaymentId AND CP2.mapJobID = @intJobID    AND CPL.PaymentType='OffSet'                                
                                      
GROUP BY CPL.ClaimID                       
                                   
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                       
     
CREATE NONCLUSTERED INDEX [IDX_CPA]
ON [dbo].#ClaimPayments (ClaimID)               
                                                
/******************************************************************                                                                       
  Store the Status reason                                                                                      
*******************************************************************/                 
                                                                                          
SET @varLogMsg = 'Store the Status reason'                                                 

CREATE TABLE #StatusReasonList                                                                                     
--DECLARE @StatusReasonList TABLE             -- QC #206720.2.1                                                                               
(                                                                                  
EventId INT,                                                                                          
PeriodId INT,                                                         
StatusReason VARCHAR(100),                                        
ProtectionType VARCHAR(100)                                                                             
)                                          
          

		                                                                                  
INSERT INTO #StatusReasonList                                                                                                                   
SELECT DISTINCT LVE.EventID,LVE.PeriodID,PRTSTRSN.ShortDescription, PRT.ShortDescription                                                             
FROM DataIOFMLLeave LVE                                                                            
INNER JOIN DataIOFMLLeaveProtectionStatus LVEPS  ON LVEPS.EventID = LVE.EventID AND LVEPS.PeriodID  =LVE.PeriodID AND LVEPS.ProtectionStatusDescription = LVE.CurrentStatus and LVEPS.mapJobID = @intJobID                                                   



LEFT JOIN DataIOFMLRefLeaveProtectionType PRT ON PRT.ProtectionTypeID = LVEPS.ProtectionTypeID and PRT.mapJobID = @intJobID                                                                               
INNER JOIN DataIOFMLRefProtectionStatusReason PRTSTRSN ON PRTSTRSN.ID = LVEPS.ProtectionStatusReasonID and PRTSTRSN.mapJobID = @intJobID                                                                                      
WHERE LVE.mapJobID=@intJobID         



                                                         
                                                                       
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                                               
                                                                                  
CREATE NONCLUSTERED INDEX [IDX_SRL]
ON [dbo].#StatusReasonList (EventID, PeriodID)
                                                                  
 /******************************************************************                                                                                    
  Add the Header Record                                                                                 
*******************************************************************/                                                                                 
                                              
SET @varLogMsg = ' Add the Header Record '                                       
                                              
INSERT INTO DataIOGenericFMLA                                                                        
 (                                                                  
 [mapJobID],                                                                         
 [mapJobRunLogID],                                                                         
 [mapDirectionFlag],                                                                         
 [mapSystemID],                                      
 [mapClientID],                   
 [mapRecordType],                                                                         
 [KeyField1],                                                                         
 [KeyField2],                                                     
 [KeyField3],         
 [Field1],                                                                         
 [Field2]                                                    
                                                           
)                                                                  
                                      
                                                                  
                                            
(                                            
SELECT DISTINCT                                                                         
 @intJobID,                                                                         
 @intJobRunLogID,                                              
 '0',                                                                         
 '1',                                                                   
 @intClientID,                                                                         
 'H',                                                                        
 'H',                                                                  
 'H',                              
 'H',                                                                    
 'H',                                        
 REPLACE(CONVERT(varchar(10), GETDATE() , 110),'-','')                                                        
)                                                              
                                                                   
                                                                
                                                            
                                                    
                                                         
/*****************************************************************                                                                                    
  Add the BAS Records                                                                                 
*******************************************************************/                                                        
                             
SET @varLogMsg = 'Add the BAS Records '                                                          
                                                                              
INSERT INTO DataIOGenericFMLA                                                                        
 (                                                                  
 [mapJobID],                                                                         
 [mapJobRunLogID],                                                                         
 [mapDirectionFlag],                             
 [mapSystemID],                                                       
 [mapClientID],                                                       
 [mapRecordType],                                                                         
 [KeyField1],                                                                         
 [KeyField2],                                                                         
 [KeyField3],                                                                         
 [Field1],                                                                         
 [Field2],                                                                         
 [Field3],                                                                       
 [Field4],                                                                         
 [Field5],                                                                         
 [Field6],                                                                         
 [Field7],                                                         
 [Field8],                                                                         
 [Field9],                                                                         
 [Field10],                              
 [Field11],                                                                  
 [Field12],                                  
 [Field13],                                                                  
 [Field14],                                                           
 [Field15],                     
 [Field16],                                                                  
 [Field17],                                        
 [Field18],                                 
 [Field19],                                                                         
 [Field20],                                                       
 [Field21],                                                                         
 [Field22],                                                                         
 [Field23],                                                                         
 [Field24],                                                                         
 [Field25],                                                           
 [Field26],                     
 [Field27],                                                                       
 [Field28],                                                 
 [Field29],                                                                  
 [Field30],                                                                  
 [Field31],                                                           
 [Field32],                           
 [Field33],                                                                  
 [Field34],                                       
 [Field35],                                                                
 [Field36],                           
 [Field37],                                                                       
 [Field38],                                                                         
 [Field39],                                                                         
 [Field40],                                                                         
 [Field41],                                                
 [Field42],                                      
 [Field43],                                      
 [Field44],                                    
 [Field45],
 [Field46],      
 [Field47],          
 [EventClaimID],              
 [EventClaimStatus],              
 [EventClaimCloseDate]                                                                        
)                                                                  
                                                                   
(                          
SELECT DISTINCT                                                                         
 @intJobID,                                                                     
 @intJobRunLogID,                                   
 '0',                                                                         
 [CL].[mapSystemID],                                                                   
 @intClientID,                                                                         
 'BAS',                                                                        
 CL.ClaimId,                                                              
 ME.MemberID,                                                                  
 CL.ClaimId,                                                                    
 'D',    --Record Type                                                                                     
 CASE --EEID  
 WHEN R8.EmployeeIdentifier IS NOT NULL THEN R8.EmployeeIdentifier  
 ELSE REPLACE(ME.SSN,'-','')  
 END,                                                              
 IA.PolicyID,       --Policy Number                                                                              
 IA.DivisionID,     --Division                         
 LST.BenefitType,     --Type of Benefit                                                             
 CASE ME.GenderCode --Gender                                       
 WHEN 'M' THEN 'M'                                        
 WHEN 'F' THEN 'F'                                        
 ELSE 'UNK'                                        
 END,                                                                  
 RTRIM(CLSpecialist.NameLast) +','+RTRIM(CLSpecialist.NameFirst), --Disability Benefits/Leave Specialist                      
 ME.Zip,    --Zip                                    
 '',  --Type of Absence                                    
 CL.ClaimID,    --STD/LTD Claim Number                                    
 IP.EligibilityGroupLabelCode,   --Eligibility Group                                        
 RIGHT('00'+CAST(IP.ChoiceID AS varchar),2),   --Choice                                                         
 REPLACE(CONVERT(VARCHAR(10), CI.LastWorkDate ,101) ,'/',''),    --Date Last Worked                                                              
 M.OCICurrentStatus,     --Claim Status                                                             
 M.OCIStatusReason,   --Claim Status Reason              
 CASE WHEN M.OCICurrentStatus = 'Open'    --Current Claim Status Date                                
 THEN REPLACE(CONVERT(VARCHAR(10), CS.BeginRowDate  ,101) ,'/','')           
   WHEN M.OCICurrentStatus = 'Closed'              
    THEN REPLACE(CONVERT(VARCHAR(10), CS.ClaimStatusEffectiveDate  ,101) ,'/','')           
 END,                              
 REPLACE(CONVERT(VARCHAR(10), CI.DisabilityBeginDate  ,101) ,'/',''),    --Disability Date              
 REPLACE(CONVERT(varchar(10), LST.BenefitBeginDate , 101),'/',''),  --Benefit Start Date                                    
 REPLACE(CONVERT(varchar(10), CI.DisabilityCertifyEndDate, 101),'/',''),  --Approved Through Date                                        
 REPLACE(CONVERT(varchar(10), (SELECT MIN(BeginDate)FROM DataIOComponentPayeeHst WHERE ClaimID = CL.ClaimID AND mapJobID = CL.mapJobID AND ComponentCode IN ('ERPSS','ERFSS','PSS','FSS','SSR','ETSS')) , 101),'/',''),  --SS Award Date                   
 (CP.PaidAmount-CP.OffSetAmount),  --Total Paid to Date                                    
 REPLACE(CONVERT(varchar(10), CL.ClaimReceiveDate , 101),'/',''),  --Claim Received Date(Leave request Date for FMLA)                                    
 REPLACE(CONVERT(varchar(10), CL.LastPaymentEndDate , 101),'/',''),  --Last Payment Date                                    
 DATEDIFF(DAY,CL.ClaimReceiveDate,CI.DisabilityBeginDate),  --Lag Days                       
 LST.PlanEarningsAmount,  --Weekly Salary                                    
 DATEDIFF(DAY,LST.BenefitBeginDate,CL.LastPaymentEndDate),  --Days Paid                                   
 '',  --FMLA Leave Number                                    
 '',  --FMLA Event Status                                                                 
 '',  --FMLA Leave Status                                 
 '',  --FMLA Leave Status Date                                    
 '',  --FMLA Closed Reason                                    
 '',  --FMLA Leave Reason                                    
 '',  --FMLA Event Start Date                                    
 '',  --FMLA Leave Start Date                                    
 '',  --FMLA Leave End Date                                    
 '',  --RTW Date                                    
 '',  --FMLA RTW Status                                         
 '',  --FMLA Intermittent Date                                    
 '',  --FMLA Intermittent Hours                                    
 '',  --Intermittent Start Time                                    
 '',  --Intermittent End time                                    
 '',  --Fit for duty received                                    
 '',  --Protections                                    
 '',  --Classification                      
 '', --Lost Days        
 '', --Empty        
 REPLACE(CONVERT(varchar(10), GetDate() , 101),'/',''),  --File Create Date                                        
 CL.ClaimId, --EventClaimID               
 M.OCICurrentStatus,    --EventClaimStatus               
 CASE WHEN M.OCICurrentStatus = 'Closed' THEN CS.ClaimStatusEffectiveDate  --EventClaimCloseDate               
 ELSE NULL              
 END                                                      
                                         
                                         
                                                             
FROM                                      
 DataIOClaim CL                                                                        
 INNER JOIN DataIOClaimantInfo CI    ON CL.ClaimID = CI.ClaimID  AND CI.mapJobID = @intJobID                                                                      
 INNER JOIN DataIOClaimStatus CS     ON CL.ClaimID = CS.ClaimID  AND CS.mapJobID = @intJobID                                                                              
 INNER JOIN DataIOIndividualAgreement IA   ON IA.ClaimID= CL.ClaimID                                
 INNER JOIN DataIOIndividualPlan IP    ON IP.ClaimID= CL.ClaimID                                                                  
 INNER JOIN DataIOMember ME  ON CL.MemberId = ME.MemberId AND ME.mapJobID = @intJobID                                
 INNER JOIN #ClaimList LST ON CL.ClaimID = LST.ClaimID                                     
 LEFT JOIN DataIOMember CLSpecialist  ON CLSpecialist.LoginUserName = CL.UserID AND CLSpecialist.mapJobID = @intJobID                      
 LEFT JOIN #ClaimPayments CP ON CP.ClaimID = LST.ClaimID                                                                
 LEFT JOIN carOCIBASClaimStatusMapping M ON M.BASEventCode = CS.ClaimStatusEventCode AND M.BASTypeCode = CS.ClaimStatusTypeCode AND M.BASReasonCode = CS.ClaimStatusReasonCode                                       
 LEFT JOIN dwMapRecord8 r8 ON r8.TaxpayerIdentifier = REPLACE(ME.SSN,'-','') AND r8.mapJobID = @intJobID            
                                    
                                      
                                                                         
WHERE                                               
 CL.mapJobID = @intJobID                                                       
                                                                 
)                                                              
                                                       
                                          
SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg                      
                                                                   
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                            
                                                       
                                                                                                               
                                                      
                                                      
/******************************************************************                                                                                    
  Add the FML Records                                                                                 
*******************************************************************/                                                        

/*                                                       
Larry Huse #206270 - Added performance tweaks to the 'Add the FML Records' section.
I removed the sub-queries and replaced them with temporary tables that were populated
immediately prior to the main query.                                                                  
*/
                                            
                                                           

SET @varLogMsg = 'FML Records: Insert INTO #MaxAddressEffectiveDates - COMPLETE'

/* lsh 10/4/16 - QC #206729 - Replaced select into with a create temporary table and insert */       

create table #MaxAddressEffectiveDates
(
SSNWithoutDashes		varchar(25) ,
SSN						varchar(25) ,
MaxAddressEffectiveDate	datetime
)

insert into #MaxAddressEffectiveDates
SELECT REPLACE(SSN,'-','') as SSNWithoutDashes,
	SSN,
	convert(datetime,Max(AddressEffectiveDate)) as MaxAddressEffectiveDate
	
FROM DataIOMember 
WHERE mapJobID = @intJobID
group by REPLACE(SSN,'-',''),
	SSN

--SELECT REPLACE(SSN,'-','') as SSNWithoutDashes,
--	SSN,
--	convert(datetime,Max(AddressEffectiveDate)) as MaxAddressEffectiveDate
	
--into #MaxAddressEffectiveDates
--FROM DataIOMember 
--WHERE mapJobID = @intJobID
--group by REPLACE(SSN,'-',''),
--	SSN

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'FML INDEX: Create #MaxAddressEffectiveDates Index - COMPLETE'
	
CREATE NONCLUSTERED INDEX [IDX_maxeffaddr]
ON #MaxAddressEffectiveDates (SSNWithoutDashes, MaxAddressEffectiveDate)

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'FML Records: Insert INTO #MaxAddressBeginDates - COMPLETE'

/* lsh 10/4/16 - QC #206729 - Replaced select into with a create temporary table and insert */       

create table #MaxAddressBeginDates
(
	PartyID					int ,
	MaxAddressBeginDate		varchar(10)
)

insert into #MaxAddressBeginDates
SELECT PartyID,
convert(varchar(10),Max(AddressBeginDate)) as MaxAddressBeginDate
FROM DataIOFMLEmployeeAddress 
WHERE mapJobID = @intJobID 
AND AddressType='Primary Address'
group by PartyID

create index ix_MaxAddressBeginDates_PartyID
on #MaxAddressBeginDates (PartyID)


--SELECT PartyID,
--convert(varchar(10),Max(AddressBeginDate)) as MaxAddressBeginDate
--into #MaxAddressBeginDates
--FROM DataIOFMLEmployeeAddress 
--WHERE mapJobID = @intJobID 
--AND AddressType='Primary Address'
--group by PartyID

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




SET @varLogMsg = 'FML Records: Insert INTO #FitForDutyReceived - COMPLETE'

/* lsh 10/4/16 - QC #206729 - Replaced select into with a create temporary table and insert */       

create table #FitForDutyReceived
(
		EventID int ,
		Periodid int
)

insert into #FitForDutyReceived
SELECT Distinct EventID,
	Periodid
FROM DataIOFMLActionHistory  --Fit for duty received                            
WHERE LeaveActionID = 13


--SELECT Distinct EventID,
--	Periodid
--into #FitForDutyReceived
--FROM DataIOFMLActionHistory  --Fit for duty received                            
--WHERE LeaveActionID = 13

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'FML INDEX: Create #FitForDutyReceived Index - COMPLETE'

CREATE NONCLUSTERED INDEX [IDX_FitForDutyReceived]
ON #FitForDutyReceived (EventID, PeriodID)

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



	 	
SET @varLogMsg = 'FML Records: Insert INTO #LeaveProtectionStatus2Records - COMPLETE'

/* lsh 10/4/16 - QC #206729 - Replaced select into with a create temporary table and insert */       

create table #LeaveProtectionStatus2Records
(
		EventID int ,
		Periodid int
)

insert into #LeaveProtectionStatus2Records
SELECT distinct EventID,
	PeriodID
FROM DataIOFMLLeaveProtectionStatus                      
WHERE ProtectionStatusReasonID = 2

		
--SELECT distinct EventID,
--	PeriodID
--into #LeaveProtectionStatus2Records
--FROM DataIOFMLLeaveProtectionStatus                      
--WHERE ProtectionStatusReasonID = 2

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR




SET @varLogMsg = 'FML INDEX: Create #LeaveProtectionStatus2Records Index - COMPLETE'

CREATE NONCLUSTERED INDEX [IDX_LeaveProtectionStatus2Records]
ON #LeaveProtectionStatus2Records (EventID, PeriodID)

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR


	 	



SET @varLogMsg = 'FML Records: Insert INTO #DaysAbsentQuantities - COMPLETE'

/* lsh 10/4/16 - QC #206729 - Replaced select into with a create temporary table and insert */       

create table #DaysAbsentQuantities
(
	DaysAbsentQuantity		decimal(12,2) ,
	EventID					int ,
	PeriodID				int
)

insert into #DaysAbsentQuantities
SELECT (SUM(HoursAbsentQuantity)/8)  as DaysAbsentQuantity,
	LVE.EventID,
	LVE.PeriodID
FROM DataIOFMLLeave LVE    
	LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     
		ON LVEIMI.EventID = LVE.EventID 
			AND LVEIMI.PeriodID  =LVE.PeriodID 
			AND LVEIMI.mapJobID = @intJobID      
			and LVEIMI.EndDate <= LVE.EndDate  
			and LVEIMI.EndDate < GETDATE()                                                                   
			and LVEIMI.BeginDate >= LVE.BeginDate 
where LVE.mapJobID = @intJobID                  
group by LVE.EventID,
	LVE.PeriodID


--SELECT (SUM(HoursAbsentQuantity)/8)  as DaysAbsentQuantity,
--	LVE.EventID,
--	LVE.PeriodID
--into #DaysAbsentQuantities
--FROM DataIOFMLLeave LVE    
--	LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     
--		ON LVEIMI.EventID = LVE.EventID 
--			AND LVEIMI.PeriodID  =LVE.PeriodID 
--			AND LVEIMI.mapJobID = @intJobID      
--			and LVEIMI.EndDate <= LVE.EndDate  
--			and LVEIMI.EndDate < GETDATE()                                                                   
--			and LVEIMI.BeginDate >= LVE.BeginDate 
--where LVE.mapJobID = @intJobID                  
--group by LVE.EventID,
--	LVE.PeriodID

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  


EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'FML INDEX: Create ##aysAbsentQuantities Index - COMPLETE'

CREATE NONCLUSTERED INDEX [IDX_DaysAbsentQuantities]
ON #DaysAbsentQuantities (EventID, PeriodID)

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

--
-- Modified per QC #206720.2.2 and QC #206720.2.3 to seperate
-- Field8, KeyField3, Field45 Mapping into independent 
-- Updates (see below) for performance improvements
-- 

SET @varLogMsg = 'INSERT the FML Records to DataIOGenericFMLA' 			  

/* lsh 10/4/16 - QC #206729 - Created #Results temporary table that will
insert the initial records into and then update that #Results table instead
of the DataIOGenericFMLA table. */       


create table #Results
(
MapJobID int,
MapSystemID int,
KeyField1 varchar(255),
KeyField2 varchar(255),
KeyField3 varchar(255),
Field1 varchar(255),
Field2 varchar(255),
Field3 varchar(255),
Field4 varchar(255),
Field5 varchar(255),
Field6 varchar(255),
Field7 varchar(255),
Field8 varchar(255),
Field9 varchar(255),
Field10 varchar(255),
Field11 varchar(255),
Field12 varchar(255),
Field13 varchar(255),
Field14 varchar(255),
Field15 varchar(255),
Field16 varchar(255),
Field17 varchar(255),
Field18 varchar(255),
Field19 varchar(255),
Field20 varchar(255),
Field21 varchar(255),
Field22 varchar(255),
Field23 varchar(255),
Field24 varchar(255),
Field25 varchar(255),
Field26 varchar(255),
Field27 varchar(255),
Field28 varchar(255),
Field29 varchar(255),
Field30 varchar(255),
Field31 varchar(255),
Field32 varchar(255),
Field33 varchar(255),
Field34 varchar(255),
Field35 varchar(255),
Field36 varchar(255),
Field37 varchar(255),
Field38 varchar(255),
Field39 varchar(255),
Field40 varchar(255),
Field41 varchar(255),
Field42 varchar(255),
Field43 varchar(255),
Field44 varchar(255),
Field45 varchar(255),
Field46 varchar(255),
Field47 varchar(255),
EventClaimID varchar(255),
EventClaimStatus varchar(255),
EventClaimCloseDate datetime,
Field69 varchar(255),
Field70 varchar(255)


)
		            
insert into #Results
(
 [MapJobID],
 [MapSystemID],
 [KeyField1],                                                                       
 [KeyField2],                                                                         
 [KeyField3],                                                                         
 [Field1],                                                                         
 [Field2],                                                                 
 [Field3],                                                                       
 [Field4],                                  
 [Field5],                                                                         
 [Field6],                                                                         
 [Field7],                                                                         
 [Field8],                                                                         
 [Field9],                                                                         
 [Field10],                                                                       
 [Field11],                                                                  
 [Field12],                                                                  
 [Field13],    
 [Field14],                                                           
 [Field15],                     
 [Field16],                                                                  
 [Field17],                                        
 [Field18],                                                                         
 [Field19],                                                        
 [Field20],                                                                       
 [Field21],                                                                         
 [Field22],                                                                         
 [Field23],                                                                         
 [Field24],                                                                         
 [Field25],                                                                         
 [Field26],                                                                         
 [Field27],                                               
 [Field28],                                                                  
 [Field29],                                                                  
 [Field30],                                                                  
 [Field31],                                                      
 [Field32],                                                          
 [Field33],                                                                  
 [Field34],                                       
 [Field35],                                                                         
 [Field36],                                                                         
 [Field37],                                                                       
 [Field38],                                                                         
 [Field39],                                          
 [Field40],                                                                         
 [Field41],                                                                         
 [Field42],                                      
 [Field43],                                      
 [Field44],                                    
 [Field45],
 [Field46],      
 [Field47],          
 [EventClaimID],              
 [EventClaimStatus],              
 [EventClaimCloseDate],
 [Field69],  -- EventID from DataIOEvent                                                                        
 [Field70]  -- PeriodID from DataIOLeave  --Seperated FMLA Leave Number into hidden fields for queries
)
SELECT DISTINCT      
 @intJobID,                -- mapJobID
 EV.[mapSystemID],           -- mapSystemID
 CAST(LVE.EventID AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR), -- Keyfield1
 ISNULL(LVEIMI.IntermittentAbsenceId,'0'),    -- Keyfield2 
 '0',  --ISNULL (ADR.SecondaryJurisdictionCode,'0'), -- Update below for Keyfield3                                                                                  
 'D',           --Record Type                                                                                                     
 CASE --EEID                
 WHEN R8.EmployeeIdentifier IS NOT NULL THEN R8.EmployeeIdentifier                
ELSE RTRIM(EM.TaxPayerID)                
 END,                                                                          
 '',       --Policy Number                                                                                            
 '',     --Division                                                                  
 'FMLA',     --Type of Benefit                                                                           
 EM.Gender, --Gender                                                                                 
 '', --Disability Benefits/Leave Specialist                                                     
 NULL, --ISNULL(ME.Zip,ADR.PostalCode),    --Zip (Seperate Update below)                                             
 CASE (LVE.PeriodTypeCode)                                                                             
  WHEN 'INT' THEN 'Intermittent'                            
  WHEN 'RED' THEN 'Reduced'                                                      
  WHEN 'FULL' THEN 'Full'                                                                             
 END,  --Type of Absence                                                  
 '',    --STD/LTD Claim Number                                         
 '',   --Eligibility Group                                                      
 '',   --Choice                                                                      
 '',    --Date Last Worked                                                                      
 '',     --Claim Status                                                   
 '',   --Claim Status Reason                                                   
 '',    --Current Claim Status Date                                                  
 '',    --Disability Date                                                  
 '',  --Benefit Start Date                                                  
 '',  --Approved Through Date                                                          
 '',  --SS Award Date                                                  
 '',  --Total Paid to Date                                                  
 REPLACE(CONVERT(varchar(10), CAST(LVE.RequestDate AS DATETIME) , 101),'/',''),  --Claim Received Date(Leave request Date for FMLA)                        
 '',  --Last Payment Date                                                  
 DATEDIFF(DAY,EV.BeginDate,EV.RequestDate),  --Lag Days                                                  
 '',  --Weekly Salary                                                  
 '',  --Days Paid                                                  
 RIGHT('0000000000' + CAST(LVE.EventID AS VARCHAR),10)   + '-' + CAST(LVE.PeriodID AS VARCHAR),  --FMLA Leave Number                                  
 CASE EV.OpenLeaveIndicatorCode   --FMLA Event Status                                                                             
  WHEN 'O' THEN 'Open'                                                                             
  WHEN 'C' THEN 'Closed'                                                                             
 END ,                                                 
 LVE.CurrentStatus,  --FMLA Leave Status                                                  
 REPLACE(CONVERT(varchar(10), CAST(LVE.UpdateDate AS DATETIME) , 101),'/',''),  --FMLA Leave Status Date                                                  
 EV.ClosedReasonCode,  --FMLA Closed Reason                                                  
 RSN.ShortDescription,  --FMLA Leave Reason                                   
 REPLACE(CONVERT(varchar(10), CAST(EV.BeginDate AS DATETIME) , 101),'/',''),  --FMLA Event Start Date                                                  
 REPLACE(CONVERT(varchar(10), CAST(LVE.BeginDate AS DATETIME) , 101),'/',''),  --FMLA Leave Start Date                                                  
 REPLACE(CONVERT(varchar(10), CAST(LVE.EndDate AS DATETIME) , 101),'/',''),  --FMLA Leave End Date                                                  
 REPLACE(CONVERT(varchar(10), CAST(EV.RTWDate AS DATETIME) , 101),'/',''),  --RTW Date                                                  
 CASE       --FMLA RTW Status                                                  
  WHEN (EV.RTWDate IS NULL) THEN NULL                                                             
 ELSE                                                             
  CASE EV.RTWDateTypeCode                                                             
   WHEN 'P' THEN 'Projected'                                               
   WHEN 'V' THEN 'Verified'               
   WHEN 'C' THEN 'Confirmed'                                            
   ELSE EV.RTWDateTypeCode                                                            
  END                                                             
 END,                                                     
 REPLACE(CONVERT(varchar(10), CAST(LVEIMI.BeginDate AS DATETIME) , 101),'/',''),  --FMLA Intermittent Date                                                  
 ISNULL(CAST(LVEIMI.HoursAbsentQuantity AS VARCHAR),' '),  --FMLA Intermittent Hours                                                
 CONVERT(varchar(10), LVEIMI.BeginDate , 108),  --Intermittent Start Time                                                  
 CONVERT(varchar(10), LVEIMI.EndDate , 108),  --Intermittent End time                                                  
 case 
	when FFDR.EventID is not null 
		then 'Y'
	else
		'N'
end,
 STUFF(       --Protections  (Field43)                           
 (                                                      
  SELECT DISTINCT ( ',' + LST.ProtectionType)                                                                
  FROM #StatusReasonList LST                                  
  WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID AND LVE.CurrentStatus IN ('Approved','Pending')                                                       
  FOR XML PATH('')                                                      
  )                                                      
 ,1,1,''), 
 REF.LongDescription,  --Classification  
 NULL, --Lost Days  (Field45) **Update Below**
 
 CASE EV.OpenLeaveIndicatorCode WHEN 'C' THEN REPLACE(CONVERT(VARCHAR(10), GETDATE()  ,101) ,'/','')  --Closed Leave Date             
 ELSE NULL              
 END,      
 REPLACE(CONVERT(varchar(10), GetDate() , 101),'/',''),  --File Create Date           
 EV.EventID, --EventClaimID               
 CASE EV.OpenLeaveIndicatorCode   --EventClaimStatus                                                                             
  WHEN 'O' THEN 'Open'                                                                             
  WHEN 'C' THEN 'Closed'                                                                             
 END,              
 CASE EV.OpenLeaveIndicatorCode WHEN 'C' THEN GETDATE()  --EventClaimCloseDate               
 ELSE NULL              
 END,
 CAST(LVE.EventID AS VARCHAR) as EventID,
 CAST(LVE.PeriodID AS VARCHAR) as PeriodID
                                                   
FROM                                                               
DataIOFMLEvent EV                                                                                      
INNER JOIN DataIOFMLLeave LVE    ON EV.EventID = LVE.EventID  AND LVE.mapJobID = EV.mapJobID                  
INNER JOIN DataIOFMLRefLeaveClassification REF ON LVE.ClassificationID = REF.ClassificationID  AND REF.mapJobID = EV.mapJobID                                                                                  
LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     ON LVEIMI.EventID = LVE.EventID AND LVEIMI.PeriodID  =LVE.PeriodID AND LVEIMI.mapJobID = EV.mapJobID                                                                          
LEFT JOIN DataIOFMLEventWorkSchedule EWS ON EV.EventID = EWS.EventID AND EWS.mapJobID = EV.mapJobID                                 
INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = EV.mapJobID
left join #MaxAddressEffectiveDates MAED
	on EM.TaxPayerID = MAED.SSNWithoutDashes
LEFT JOIN DataIOMember ME ON MAED.SSN = ME.SSN AND  ME.mapJobID = @intJobID       
AND ME.AddressEffectiveDate = MAED.MaxAddressEffectiveDate 
LEFT JOIN dwMapRecord8 R8 ON R8.TaxPayerIdentifier = EM.TaxPayerID AND  R8.mapJobID = EV.mapJobID      
left join #MaxAddressBeginDates MABD 
	on EV.EmployeePartyID = MABD.PartyID
LEFT JOIN DataIOFMLEmployeeAddress ADR  ON ADR.PartyID = EV.EmployeePartyID AND ADR.mapJobID = @intJobID AND ADR.AddressType='Primary Address'      
AND ADR.AddressBeginDate= MABD.MaxAddressBeginDate 

LEFT JOIN DataIOFMLRefReasonForLeave RSN  ON EV.ReasonForLeaveID = RSN.ID  AND RSN.mapJobID = EV.mapJobID                                                                          
left join #FitForDutyReceived FFDR on LVE.EventID = FFDR.EventID and LVE.PeriodID = FFDR.PeriodID
left join #LeaveProtectionStatus2Records LPS2R on LVE.EventID = LPS2R.EventID and LVE.PeriodID = LPS2R.PeriodID

WHERE                                                                       
EV.mapJobID = @intJobID                                      

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                        



SET @varLogMsg = 'Update Zip Code (Field8), Keyfield3'



UPDATE DO
SET Field8 = ISNULL(ME.Zip,ADR.PostalCode) ,    --Zip                                                  
    KeyField3 = ISNULL (ADR.SecondaryJurisdictionCode,'0')
FROM #Results DO
INNER JOIN DataIOFMLEvent EV 
    ON EV.mapJobID = DO.mapJobID
	AND EV.EventID = DO.Field69
INNER JOIN DataIOFMLEmployee EM 
    ON EM.PartyID = EV.EmployeePartyID 
	AND EV.mapJobID = DO.mapJobID  
left join #MaxAddressBeginDates MABD 
	on EV.EmployeePartyID = MABD.PartyID
LEFT JOIN DataIOFMLEmployeeAddress ADR 
   ON ADR.PartyID = EV.EmployeePartyID 
   AND ADR.mapJobID = DO.mapJobID
   AND ADR.AddressType='Primary Address'      
   AND ADR.AddressBeginDate= MABD.MaxAddressBeginDate 
LEFT JOIN #MaxAddressEffectiveDates MAED
	ON EM.TaxPayerID = MAED.SSNWithoutDashes
LEFT JOIN DataIOMember ME 
    ON MAED.SSN = ME.SSN 
	AND  ME.mapJobID = DO.mapJobID       
    AND ME.AddressEffectiveDate = MAED.MaxAddressEffectiveDate 
WHERE DO.mapJobID  = @intJobID

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                        

SET @varLogMsg = 'Lost Days Update (Field45)'



UPDATE DO
SET Field45 =   CAST(CASE WHEN LVE.CurrentStatus != 'Approved'  THEN '0'  --Lost Days                       
                   WHEN LPS2R.EventID is not null then '0'
                   WHEN LVE.EndDate < LVE.BeginDate  THEN '0'                                     
                   WHEN LVE.PeriodTypeCode = 'FULL'  THEN (SELECT(SELECT DATEDIFF(DAY,LVE.BeginDate,LVE.EndDate) + 1)/7)*((EWS.AverageHoursWorkedPerWeekQuantity/40)*5)                              
                   WHEN LVE.PeriodTypeCode = 'REDUCED'  THEN (SELECT(SELECT DATEDIFF(DAY,LVE.BeginDate,LVE.EndDate) + 1)/7)*((LVE.HoursPerWeekScheduledOffQuantity/40)*5)                              
                   WHEN LVE.PeriodTypeCode = 'INT'  THEN DAQ.DaysAbsentQuantity
                END AS DECIMAL(12,2) )
FROM #Results DO
  INNER JOIN DataIOFMLEvent EV
    ON EV.mapJobID = DO.mapJobID
	AND EV.EventID = DO.Field69
  INNER JOIN DataIOFMLLeave LVE    
   ON EV.EventID = LVE.EventID  
   AND LVE.mapJobID = @intJobID    
   AND LVE.PeriodID = DO.Field70
   LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     
   ON LVEIMI.EventID = LVE.EventID 
   AND LVEIMI.PeriodID  =LVE.PeriodID 
   AND LVEIMI.mapJobID = @intJobID                                                                          
   LEFT JOIN #LeaveProtectionStatus2Records LPS2R 
     on LVE.EventID = LPS2R.EventID
	 and LVE.PeriodID = LPS2R.PeriodID
  LEFT JOIN DataIOFMLEventWorkSchedule EWS 
    ON EV.EventID = EWS.EventID 
	AND EWS.mapJobID = @intJobID    
   LEFT JOIN #DaysAbsentQuantities DAQ 
	ON LVEIMI.EventID = DAQ.EventID 
	AND LVEIMI.PeriodID = DAQ.PeriodID 

WHERE DO.mapJobID  = @intJobID

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                        



	                                                            
INSERT INTO DataIOGenericFMLA                                                                      
(                                                                  
 [mapJobID],                                                                         
 [mapJobRunLogID],                                                                         
 [mapDirectionFlag],                                                          
 [mapSystemID],                                                 
 [mapClientID],                                                       
 [mapRecordType],                                                                         
 [KeyField1],                                                                       
 [KeyField2],                                                                         
 [KeyField3],                                                                         
 [Field1],                                                                         
 [Field2],                                                                 
 [Field3],                                                                       
 [Field4],                                  
 [Field5],                                                                         
 [Field6],                                                                         
 [Field7],                                                                         
 [Field8],                                                                         
 [Field9],                                                                         
 [Field10],                                                                       
 [Field11],                                                                  
 [Field12],                                                                  
 [Field13],    
 [Field14],                                                           
 [Field15],                     
 [Field16],                                                                  
 [Field17],                                        
 [Field18],                                                                         
 [Field19],                                                        
 [Field20],                                                                       
 [Field21],                                                                         
 [Field22],                                                                         
 [Field23],                                                                         
 [Field24],                                                                         
 [Field25],                                                                         
 [Field26],                                                                         
 [Field27],                                               
 [Field28],                                                                  
 [Field29],                                                                  
 [Field30],                                                                  
 [Field31],                                                      
 [Field32],                                                          
 [Field33],                                                                  
 [Field34],                                       
 [Field35],                                                                         
 [Field36],                                                                         
 [Field37],                                                                       
 [Field38],                                                                         
 [Field39],                                          
 [Field40],                                                                         
 [Field41],                                                                         
 [Field42],                                      
 [Field43],                                      
 [Field44],                                    
 [Field45],
 [Field46],      
 [Field47],          
 [EventClaimID],              
 [EventClaimStatus],              
 [EventClaimCloseDate],
 [Field69],  -- EventID from DataIOEvent                                                                        
 [Field70]  -- PeriodID from DataIOLeave  --Seperated FMLA Leave Number into hidden fields for queries
                                                            
)                                                

SELECT DISTINCT                                                                                       
 @intJobID,                -- mapJobID
 @intJobRunLogID,           -- mapJobRunLogID                                                                
 '0',                        -- mapDirectionID                                                                                 
[mapSystemID],           -- mapSystemID
 @intClientID,                 -- mapClientID                                                                         
 'FML',                        -- mapRecordType       
 [KeyField1],                                                                       
 [KeyField2],                                                                         
 [KeyField3],                                                                         
 [Field1],                                                                         
 [Field2],                                                                 
 [Field3],                                                                       
 [Field4],                                  
 [Field5],                                                                         
 [Field6],                                                                         
 [Field7],                                                                         
 [Field8],                                                                         
 [Field9],                                                                         
 [Field10],                                                                       
 [Field11],                                                                  
 [Field12],                                                                  
 [Field13],    
 [Field14],                                                           
 [Field15],                     
 [Field16],                                                                  
 [Field17],                                        
 [Field18],                                                                         
 [Field19],                                                        
 [Field20],                                                                       
 [Field21],                                                                         
 [Field22],                                                                         
 [Field23],                                                                         
 [Field24],                                                                         
 [Field25],                                                                         
 [Field26],                                                                         
 [Field27],                                               
 [Field28],                                                                  
 [Field29],                                                                  
 [Field30],                                                                  
 [Field31],                                                      
 [Field32],                                                          
 [Field33],                                                                  
 [Field34],                                       
 [Field35],                                                                         
 [Field36],                                                                         
 [Field37],                                                                       
 [Field38],                                                                         
 [Field39],                                          
 [Field40],                                                                         
 [Field41],                                                                         
 [Field42],                                      
 [Field43],                                      
 [Field44],                                    
 [Field45],
 [Field46],      
 [Field47],          
 [EventClaimID],              
 [EventClaimStatus],              
 [EventClaimCloseDate],
 [Field69],  -- EventID from DataIOEvent                                                                        
 [Field70]  -- PeriodID from DataIOLeave  --Seperated FMLA Leave Number into hidden fields for queries
from #Results


--SELECT DISTINCT                                                                                       
-- @intJobID,                -- mapJobID
-- @intJobRunLogID,           -- mapJobRunLogID                                                                
-- '0',                        -- mapDirectionID                                                                                 
-- EV.[mapSystemID],           -- mapSystemID
-- @intClientID,                 -- mapClientID                                                                         
-- 'FML',                        -- mapRecordType                                                                                
-- CAST(LVE.EventID AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR), -- Keyfield1
-- ISNULL(LVEIMI.IntermittentAbsenceId,'0'),    -- Keyfield2 
-- '0',  --ISNULL (ADR.SecondaryJurisdictionCode,'0'), -- Update below for Keyfield3                                                                                  
-- 'D',           --Record Type                                                                                                     
-- CASE --EEID                
-- WHEN R8.EmployeeIdentifier IS NOT NULL THEN R8.EmployeeIdentifier                
--ELSE RTRIM(EM.TaxPayerID)                
-- END,                                                                          
-- '',       --Policy Number                                                                                            
-- '',     --Division                                                                  
-- 'FMLA',     --Type of Benefit                                                                           
-- EM.Gender, --Gender                                                                                 
-- '', --Disability Benefits/Leave Specialist                                                     
-- NULL, --ISNULL(ME.Zip,ADR.PostalCode),    --Zip (Seperate Update below)                                             
-- CASE (LVE.PeriodTypeCode)                                                                             
--  WHEN 'INT' THEN 'Intermittent'                            
--  WHEN 'RED' THEN 'Reduced'                                                      
--  WHEN 'FULL' THEN 'Full'                                                                             
-- END,  --Type of Absence                                                  
-- '',    --STD/LTD Claim Number                                         
-- '',   --Eligibility Group                                                      
-- '',   --Choice                                                                      
-- '',    --Date Last Worked                                                                      
-- '',     --Claim Status                                                   
-- '',   --Claim Status Reason                                                   
-- '',    --Current Claim Status Date                                                  
-- '',    --Disability Date                                                  
-- '',  --Benefit Start Date                                                  
-- '',  --Approved Through Date                                                          
-- '',  --SS Award Date                                                  
-- '',  --Total Paid to Date                                                  
-- REPLACE(CONVERT(varchar(10), CAST(LVE.RequestDate AS DATETIME) , 101),'/',''),  --Claim Received Date(Leave request Date for FMLA)                        
-- '',  --Last Payment Date                                                  
-- DATEDIFF(DAY,EV.BeginDate,EV.RequestDate),  --Lag Days                                                  
-- '',  --Weekly Salary                                                  
-- '',  --Days Paid                                                  
-- RIGHT('0000000000' + CAST(LVE.EventID AS VARCHAR),10)   + '-' + CAST(LVE.PeriodID AS VARCHAR),  --FMLA Leave Number                                  
-- CASE EV.OpenLeaveIndicatorCode   --FMLA Event Status                                                                             
--  WHEN 'O' THEN 'Open'                                                                             
--  WHEN 'C' THEN 'Closed'                                                                             
-- END ,                                                 
-- LVE.CurrentStatus,  --FMLA Leave Status                                                  
-- REPLACE(CONVERT(varchar(10), CAST(LVE.UpdateDate AS DATETIME) , 101),'/',''),  --FMLA Leave Status Date                                                  
-- EV.ClosedReasonCode,  --FMLA Closed Reason                                                  
-- RSN.ShortDescription,  --FMLA Leave Reason                                   
-- REPLACE(CONVERT(varchar(10), CAST(EV.BeginDate AS DATETIME) , 101),'/',''),  --FMLA Event Start Date                                                  
-- REPLACE(CONVERT(varchar(10), CAST(LVE.BeginDate AS DATETIME) , 101),'/',''),  --FMLA Leave Start Date                                                  
-- REPLACE(CONVERT(varchar(10), CAST(LVE.EndDate AS DATETIME) , 101),'/',''),  --FMLA Leave End Date                                                  
-- REPLACE(CONVERT(varchar(10), CAST(EV.RTWDate AS DATETIME) , 101),'/',''),  --RTW Date                                                  
-- CASE       --FMLA RTW Status                                                  
--  WHEN (EV.RTWDate IS NULL) THEN NULL                                                             
-- ELSE                                                             
--  CASE EV.RTWDateTypeCode                                                             
--   WHEN 'P' THEN 'Projected'                                               
--   WHEN 'V' THEN 'Verified'               
--   WHEN 'C' THEN 'Confirmed'                                            
--   ELSE EV.RTWDateTypeCode                                                            
--  END                                                             
-- END,                                                     
-- REPLACE(CONVERT(varchar(10), CAST(LVEIMI.BeginDate AS DATETIME) , 101),'/',''),  --FMLA Intermittent Date                                                  
-- ISNULL(CAST(LVEIMI.HoursAbsentQuantity AS VARCHAR),' '),  --FMLA Intermittent Hours                                                
-- CONVERT(varchar(10), LVEIMI.BeginDate , 108),  --Intermittent Start Time                                                  
-- CONVERT(varchar(10), LVEIMI.EndDate , 108),  --Intermittent End time                                                  
-- case 
--	when FFDR.EventID is not null 
--		then 'Y'
--	else
--		'N'
--end,
-- STUFF(       --Protections  (Field43)                           
-- (                                                      
--  SELECT DISTINCT ( ',' + LST.ProtectionType)                                                                
--  FROM #StatusReasonList LST                                  
--  WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID AND LVE.CurrentStatus IN ('Approved','Pending')                                                       
--  FOR XML PATH('')                                                      
--  )                                                      
-- ,1,1,''), 
-- REF.LongDescription,  --Classification  
-- NULL, --Lost Days  (Field45) **Update Below**
 
-- CASE EV.OpenLeaveIndicatorCode WHEN 'C' THEN REPLACE(CONVERT(VARCHAR(10), GETDATE()  ,101) ,'/','')  --Closed Leave Date             
-- ELSE NULL              
-- END,      
-- REPLACE(CONVERT(varchar(10), GetDate() , 101),'/',''),  --File Create Date           
-- EV.EventID, --EventClaimID               
-- CASE EV.OpenLeaveIndicatorCode   --EventClaimStatus                                                                             
--  WHEN 'O' THEN 'Open'                                                                             
--  WHEN 'C' THEN 'Closed'                                                                             
-- END,              
-- CASE EV.OpenLeaveIndicatorCode WHEN 'C' THEN GETDATE()  --EventClaimCloseDate               
-- ELSE NULL              
-- END,
-- CAST(LVE.EventID AS VARCHAR) as EventID,
-- CAST(LVE.PeriodID AS VARCHAR) as PeriodID
                                                   
--FROM                                                               
--DataIOFMLEvent EV                                                                                      
--INNER JOIN DataIOFMLLeave LVE    ON EV.EventID = LVE.EventID  AND LVE.mapJobID = EV.mapJobID                  
--INNER JOIN DataIOFMLRefLeaveClassification REF ON LVE.ClassificationID = REF.ClassificationID  AND REF.mapJobID = EV.mapJobID                                                                                  
--LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     ON LVEIMI.EventID = LVE.EventID AND LVEIMI.PeriodID  =LVE.PeriodID AND LVEIMI.mapJobID = EV.mapJobID                                                                          
--LEFT JOIN DataIOFMLEventWorkSchedule EWS ON EV.EventID = EWS.EventID AND EWS.mapJobID = EV.mapJobID                                 
--INNER JOIN DataIOFMLEmployee EM  ON EM.PartyID = EV.EmployeePartyID AND EM.mapJobID = EV.mapJobID
--left join #MaxAddressEffectiveDates MAED
--	on EM.TaxPayerID = MAED.SSNWithoutDashes
--LEFT JOIN DataIOMember ME ON MAED.SSN = ME.SSN AND  ME.mapJobID = @intJobID       
--AND ME.AddressEffectiveDate = MAED.MaxAddressEffectiveDate 
--LEFT JOIN dwMapRecord8 R8 ON R8.TaxPayerIdentifier = EM.TaxPayerID AND  R8.mapJobID = EV.mapJobID      
--left join #MaxAddressBeginDates MABD 
--	on EV.EmployeePartyID = MABD.PartyID
--LEFT JOIN DataIOFMLEmployeeAddress ADR  ON ADR.PartyID = EV.EmployeePartyID AND ADR.mapJobID = @intJobID AND ADR.AddressType='Primary Address'      
--AND ADR.AddressBeginDate= MABD.MaxAddressBeginDate 

--LEFT JOIN DataIOFMLRefReasonForLeave RSN  ON EV.ReasonForLeaveID = RSN.ID  AND RSN.mapJobID = EV.mapJobID                                                                          
--left join #FitForDutyReceived FFDR on LVE.EventID = FFDR.EventID and LVE.PeriodID = FFDR.PeriodID
--left join #LeaveProtectionStatus2Records LPS2R on LVE.EventID = LPS2R.EventID and LVE.PeriodID = LPS2R.PeriodID

--WHERE                                                                       
--EV.mapJobID = @intJobID                                      

SET @iRowCount = @@ROWCOUNT                      

SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                        





-- QC #206720.2.2
--
-- Field8 & KeyField3  - Update Zip, Keyfield3 
-- removed from main select to seperate update
-- for performance reasons                   
--                   
--

--SET @varLogMsg = 'Update Zip Code (Field8), Keyfield3'

--UPDATE DO
--SET Field8 = ISNULL(ME.Zip,ADR.PostalCode) ,    --Zip                                                  
--    KeyField3 = ISNULL (ADR.SecondaryJurisdictionCode,'0')
--FROM DataIOGenericFMLA DO
--INNER JOIN DataIOFMLEvent EV 
--    ON EV.mapJobID = DO.mapJobID
--	AND EV.EventID = DO.Field69
--INNER JOIN DataIOFMLEmployee EM 
--    ON EM.PartyID = EV.EmployeePartyID 
--	AND EV.mapJobID = DO.mapJobID  
--left join #MaxAddressBeginDates MABD 
--	on EV.EmployeePartyID = MABD.PartyID
--LEFT JOIN DataIOFMLEmployeeAddress ADR 
--   ON ADR.PartyID = EV.EmployeePartyID 
--   AND ADR.mapJobID = DO.mapJobID
--   AND ADR.AddressType='Primary Address'      
--   AND ADR.AddressBeginDate= MABD.MaxAddressBeginDate 
--LEFT JOIN #MaxAddressEffectiveDates MAED
--	ON EM.TaxPayerID = MAED.SSNWithoutDashes
--LEFT JOIN DataIOMember ME 
--    ON MAED.SSN = ME.SSN 
--	AND  ME.mapJobID = DO.mapJobID       
--    AND ME.AddressEffectiveDate = MAED.MaxAddressEffectiveDate 
--WHERE DO.mapJobID  = @intJobID

--SET @iRowCount = @@ROWCOUNT                      

--SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

--EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                        









---- QC #206720.2.3
----
---- Field45 - Update Lost Days
---- removed from main select to seperate update
---- for performance reasons                   
---- DaysAbsentQuantities Updates                   
----

--SET @varLogMsg = 'Lost Days Update (Field45)'

--UPDATE DO
--SET Field45 =   CAST(CASE WHEN LVE.CurrentStatus != 'Approved'  THEN '0'  --Lost Days                       
--                   WHEN LPS2R.EventID is not null then '0'
--                   WHEN LVE.EndDate < LVE.BeginDate  THEN '0'                                     
--                   WHEN LVE.PeriodTypeCode = 'FULL'  THEN (SELECT(SELECT DATEDIFF(DAY,LVE.BeginDate,LVE.EndDate) + 1)/7)*((EWS.AverageHoursWorkedPerWeekQuantity/40)*5)                              
--                   WHEN LVE.PeriodTypeCode = 'REDUCED'  THEN (SELECT(SELECT DATEDIFF(DAY,LVE.BeginDate,LVE.EndDate) + 1)/7)*((LVE.HoursPerWeekScheduledOffQuantity/40)*5)                              
--                   WHEN LVE.PeriodTypeCode = 'INT'  THEN DAQ.DaysAbsentQuantity
--                END AS DECIMAL(12,2) )
--FROM DataIOGenericFMLA DO
--  INNER JOIN DataIOFMLEvent EV
--    ON EV.mapJobID = DO.mapJobID
--	AND EV.EventID = DO.Field69
--  INNER JOIN DataIOFMLLeave LVE    
--   ON EV.EventID = LVE.EventID  
--   AND LVE.mapJobID = @intJobID    
--   AND LVE.PeriodID = DO.Field70
--   LEFT JOIN DataIOFMLLeaveIntermittentAbsence LVEIMI     
--   ON LVEIMI.EventID = LVE.EventID 
--   AND LVEIMI.PeriodID  =LVE.PeriodID 
--   AND LVEIMI.mapJobID = @intJobID                                                                          
--   LEFT JOIN #LeaveProtectionStatus2Records LPS2R 
--     on LVE.EventID = LPS2R.EventID
--	 and LVE.PeriodID = LPS2R.PeriodID
--  LEFT JOIN DataIOFMLEventWorkSchedule EWS 
--    ON EV.EventID = EWS.EventID 
--	AND EWS.mapJobID = @intJobID    
--   LEFT JOIN #DaysAbsentQuantities DAQ 
--	ON LVEIMI.EventID = DAQ.EventID 
--	AND LVEIMI.PeriodID = DAQ.PeriodID 

--WHERE DO.mapJobID  = @intJobID
--AND DO.mapRecordType = 'FML'

--SET @iRowCount = @@ROWCOUNT                      

--SET @varLogMsg = '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ') ' +  @varLogMsg  

--EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                        
                                                           
                                  
 /******************************************************************                                                                                    
  Add the Trailer Record                             
*******************************************************************/                                                                                 
                                              
SET @varLogMsg = ' Add the Trailer Record '                                                   
                                              
INSERT INTO DataIOGenericFMLA                                                                        
 (                                                                  
 [mapJobID],                                                                         
 [mapJobRunLogID],                                                                         
 [mapDirectionFlag],                                                       
 [mapSystemID],                           
 [mapClientID],                                                                
 [mapRecordType],                                                                         
 [KeyField1],                         
 [KeyField2],                                                                         
 [KeyField3],                                                                         
 [Field1],                                      
 [Field2]                                                                      
                                                           
)                                                                  
                                                                  
                                                                  
                                                                  
(                                            
SELECT DISTINCT                                                                         
 @intJobID,                                                                         
 @intJobRunLogID,                                         
 '0',                                                                         
 '1',                                                                   
 @intClientID,                                                               
 'T',                                                                        
 'T',                                                                  
 'T',                                                                  
 'T',                                                                    
 'T', --Record Type                                       
 '0' --Record Count (Track Changes)                       
)                                                              
                                                                   
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                   
  
drop table #ClaimList
drop table #ClaimPaymentList
drop table #ClaimPayments
drop table #DaysAbsentQuantities
drop table #FitForDutyReceived
drop table #LeaveProtectionStatus2Records
drop table #MaxAddressBeginDates
drop table #MaxAddressEffectiveDates
drop table #StatusReasonList
drop table #Results
                                                                                
                                                                      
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
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                      
                                                                         
                                                                         
   RAISERROR(@varMessage, 16, 1)                                                                      
                                            
   END CATCH; 




go
dba.stagetodbo
go
