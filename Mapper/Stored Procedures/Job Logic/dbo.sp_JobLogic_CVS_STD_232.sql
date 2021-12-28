CREATE PROCEDURE stage.sp_JobLogic_CVS_STD_232  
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
  
Authors : Larry Huse 3/4/2021 - TASK0518123
     
History : 

Notes :  
  
*******************************************************************/  

DECLARE @varMessage VARCHAR(255)                        
DECLARE @varSPName VARCHAR(50)                        
                        
DECLARE @varStoredProc VARCHAR(200)                        
DECLARE @varLogMsg  VARCHAR(500)                        
DECLARE @nDetailRecordCount INT                        
DECLARE @vcRegValue VARCHAR(255)                    
                     
DECLARE @runDate DATETIME 
declare @BasRunDate datetime
  
BEGIN TRY  
  
SET @varSPName = object_name(@@procid)    
  
/******************************************************************
  Set Run Date
*******************************************************************/	
SET @varLogMsg = 'Set Run Date'	

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'JobRunDate',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	Set @runDate = Convert (DateTime, convert(varchar(20),getdate(),112))      
END
ELSE
BEGIN
	SET @runDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
       
Select @BasRunDate = dateadd(dd,-1,@runDate)

 
 select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))
	   
	              
/******************************************************************                        
  Detail Record Mapping                        
*******************************************************************/                        
                         
SET @varLogMsg = 'Detail Record Mapping';                      

 
 
INSERT INTO  DataIOGeneric_232                       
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
 Field2,                      
 Field3,                      
 Field4,                      
 Field5,                      
 Field6,                      
 Field7,                      
 Field8,                      
 Field9,                      
 Field10,                      
 Field11,                      
 Field12,
 Field13
)                        
SELECT DISTINCT                      
 @intJobID,                                -- mapJobID                        
 @intJobRunLogID,                              -- mapJobRunLogID                        
 0,                                  -- mapDirectionFlag                        
 @intSystemID,                               -- mapSystemID                        
 @intClientID,                               -- mapClientID                        
 'A',                                 -- mapRecordType                        
 CP.ClaimID,                               -- KeyField1                        
 CP.ClaimID,                               -- KeyField2  
 CP.ClaimID,                               -- KeyField3  
 case 
			when len(ltrim(rtrim(CLI.EmployeeID))) > 0
				then ltrim(rtrim(cli.EmployeeID))
			else 
				ltrim(rtrim(elig.employeeid))
		end, -- Field1
 '001',
 REPLACE(CONVERT(varchar(10), CI.LastWorkDate, 121),'-','/'),                 -- Field3   -- DateLastWorked  
 replace(convert(varchar(10), CI.DisabilityBeginDate, 121),'-','/'), -- Field4
 replace(convert(varchar(10), DateAdd (d, 1, 
				IsNull (STD.UserEliminationPeriodEndDate
					,STD.PlanEliminationPeriodEndDate)), 121),'-','/'), -- Field5 BenefitBeginDate
 replace(convert(varchar(10), CI.DisabilityCertifyEndDate, 121),'-','/'), -- Approved through date 
 case
	when CD.PrimaryDiagnosisCode in ('650','646.90','646.9','669.70','669.7','669.71','O80','O26.9','O82')
		then 'PREGMAT'
	when CD.SecondaryDiagnosisCode in ('650','646.90','646.9','669.70','669.7','669.71','O80','O26.9','O82')
		then 'PREGMAT'
	else
		'EHC'
end,
M.CLI_CurrentStatus,							-- Current Status 
M.CLI_StatusReason,							-- Current Status Reason
replace(convert(varchar(10),
							case
								when CS.ClaimStatusEffectiveDate is not null
									then CS.ClaimStatusEffectiveDate
								else
									CS.RowCreateDate
							end
					,121),'-','/'),
replace(convert(varchar(10),CI.ActualMaternityDeliveryDate,121),'-','/'),
CP.ClaimID,
'cvscasestd'


 FROM                 
 DataIOClaim_232 CP                 
 LEFT JOIN DataIOMember_232 MEM                      
  ON  CP.MemberID = MEM.MemberID AND MEM.mapJobID =@intJobID                
 INNER JOIN  DataIOClaimantInfo_232 CI                        
  ON  CP.ClaimID = CI.ClaimID  
	AND CI.mapJobID=@intJobID   
	and CI.LastWorkDate <= dateadd(dd,21,@runDate)
INNER JOIN DataIOInsuredClaimInfo_232 CLI
	ON CLI.mapJobID = CP.mapJobID
	AND CLI.ClaimID = CP.ClaimID
 INNER JOIN DataIOIndividualAgreement_232 IA                          
  ON CP.ClaimID = IA.ClaimID   AND IA.mapJobID =@intJobID                       
 INNER JOIN DataIOClaimStatus_232 CS            
  ON CP.ClaimID = CS.ClaimID            
  AND CP.mapJobID = CS.mapJobID        
	and cast( CS.BeginRowDate as Date) <= @BasRunDate
	and CS.EndRowDate >= @BasRunDate
	and CS.ClaimStatusTypeCode != 'MUERR'
 INNER JOIN car_CLI_BASClaimStatusMapping M            
  ON M.BASEventCode = CS.ClaimStatusEventCode            
  AND M.BASTypeCode = CS.ClaimStatusTypeCode            
  AND M.BASReasonCode = CS.ClaimStatusReasonCode   
  inner join DataIOClaimDiagnosis_232 CD
	on CD.SourceClaimID = CP.ClaimID
		and CD.mapJobID = CP.mapJobID
		and CD.PrimaryDiagnosisTypeID = 10743 
	Left Outer Join DataIOSTDClaimCoverage_232 STD  
		On		CP.SubscriberID = STD.SubscriberID  
			and	CP.ClaimID = STD.ClaimID  
			and	CP.mapJobID = STD.mapJobID  
			and	CP.mapDirectionFlag = STD.mapDirectionFlag  
    left JOIN DataIOMember_232 CCS      
    ON CCS.mapJobID = MEM.mapJobID      
    AND CCS.LoginUserName = CP.UserID 
 LEFT JOIN DataIOTCSDemo_232 ELIG                    
   ON  REPLACE(MEM.SSN,'-','') = ELIG.EmployeeTaxPayerId  
		AND MEM.mapJobID = ELIG.mapJobID                       
WHERE CP.mapJobId=@intJobID  
                      
SET @nDetailRecordCount=@@ROWCOUNT                      

                      
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                         
                        
                  
                        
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

go
dba.stagetodbo
go
