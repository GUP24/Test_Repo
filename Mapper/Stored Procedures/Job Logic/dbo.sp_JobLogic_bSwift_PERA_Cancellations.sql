CREATE PROCEDURE stage.sp_JobLogic_bSwift_PERA_Cancellations          
(          
 @intClientID    as int,          
    @intJobID      as int,          
    @intSystemID  as int,          
    @intJobRunLogID  as int,          
    @intTestMode    as int,          
    @intAuditMode    as int,          
    @intTrackChanges as int          
          
) AS          
          
/******************************************************************          
Purpose : This SP will insert Job Specific data to the DataIOGenericBSWIFT table    
    
Returns :    
    
Authors : Larry Huse 7/17/17 - QC 207571   
    
History : 
Notes:  
Example: EXECUTE [sp_JobLogic_bSwift_PERA_C03] 7029 ,2699 ,3 ,-1 ,0 ,0 ,1          
*******************************************************************/          
          
DECLARE @intError    int          
DECLARE @varMessage    varchar(255)          
DECLARE @varSPName    varchar(200)          
      
DECLARE @varLogMsg    varchar(500)          
          
DECLARE @vcRegValue VARCHAR(255)          
          
DECLARE @PlanYearStartText VARCHAR(20)          
DECLARE @PlanYearStartDate DATE        
Declare @RunDate DateTime      

declare @PlanIDsRegistry varchar(max)

      
/*          
 DECLARE @intClientID  int          
 DECLARE @intJobID   int          
 DECLARE @intJobRunLogID  int          
 DECLARE @intTestMode  int          
 DECLARE @intAuditMode  int          
 DECLARE @intTrackChanges int          
          
 SET  @intClientID  = 7029          
 SET  @intJobID    = 2699          
 SET  @intJobRunLogID  = -1          
 SET  @intTestMode   = 1          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 0          
*/          
          
BEGIN TRY          
          
SET @varSPName = object_name(@@procid)      
          
SET @vcRegValue = NULL        

EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                     
       'PlanIDs',                    
       @vcRegValue OUTPUT    

select @PlanIDsRegistry = @vcRegValue



SET @varLogMsg = 'Insert cancellation data to Generic table'          
          
INSERT INTO DataIOGenericBSWIFT          
(          
 [mapDataChangeDate],          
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
 [Field13]          
)          
SELECT          
 GETDATE(),          
 @intJobID,          
 @intJobRunLogID,          
 '0',          
 @intSystemID,          
 @intClientID,        
 'D',  
 ME.SSN,          
 MC.PlanID,          
 ME.SSN,          
ME.LocationCode, 
	CLO.LocationName, 
	ME.SSN,
	case
		when ME.EmploymentStatusCode = 1
			then 'Active'
		when ME.EmploymentStatusCode = 2
			then 'Inactive'
		when ME.EmploymentStatusCode = 3
			then 'Retirement'
	end,
	case
		when MCDPayType.Answer = 'Payroll'
			then 'Payroll Billed'
		when MCDPayType.Answer = 'ACH'
			then 'Direct Bill - ACH'
		when MCDPayType.Answer = 'Paper'
			then 'Direct Bill - Paper'
	end,
	ME.NameLast,
	ME.NameFirst,
	convert(varchar,convert(int,MC.CoverageAmount1)) + ' Units',
	MC.SubscriberCost,
	case
		when MC.ElectionTypeCode = 45
			then 'Non-Payment of Contributions'
		else
			'Voluntary Cancellation'
	end,
	'No Coverage',
	0,
	case
		when MC.BenefitID = 110
			then MCDPaidThroughDate110.Answer
		when MC.BenefitID = 105
			then MCDPaidThroughDate105.Answer
		when MC.BenefitID = 9
			then MCDPaidThroughDate9.Answer
	end
from dbo.dataiomember ME
	inner join DataIOClientLocation CLO
		on ME.LocationCode2 = CLO.LocationID
			and ME.mapJobID = CLO.mapJobID
	inner join dbo.DataIOMemberCoverage MC
		on ME.MemberID = MC.MemberID
			and ME.mapJobID = MC.mapJobID
			and isnull(MC.CoverageEndDate,'99991231') != '99991231'
			and MC.BenefitID in (110,105,9)
			and MC.mapErrorCode is null
			and MC.PlanID in (SELECT * FROM Split(@PlanIDsRegistry,','))           
	inner join dbo.DataIOMemberCustomDemographic MCDPayType
		on ME.MemberID = MCDPayType.MemberID
			and ME.mapJobID = MCDPayType.mapJobID
			and MCDPayType.fieldID = 11
			and MCDPayType.mapErrorCode is null
	left join dbo.DataIOMemberCustomDemographic MCDPaidThroughDate110
		on ME.MemberID = MCDPaidThroughDate110.MemberID
			and ME.mapJobID = MCDPaidThroughDate110.mapJobID
			and MCDPaidThroughDate110.fieldID = 1
			and MCDPaidThroughDate110.mapErrorCode is null
	left join dbo.DataIOMemberCustomDemographic MCDPaidThroughDate105
		on ME.MemberID = MCDPaidThroughDate105.MemberID
			and ME.mapJobID = MCDPaidThroughDate105.mapJobID
			and MCDPaidThroughDate105.fieldID = 2
			and MCDPaidThroughDate105.mapErrorCode is null
	left join dbo.DataIOMemberCustomDemographic MCDPaidThroughDate9
		on ME.MemberID = MCDPaidThroughDate9.MemberID
			and ME.mapJobID = MCDPaidThroughDate9.mapJobID
			and MCDPaidThroughDate9.fieldID = 3
			and MCDPaidThroughDate9.mapErrorCode is null
where ME.mapjobid = @intJobID
and ME.EmploymentStatusCode != 0
and ME.mapErrorCode is null
     
EXEC sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varSPName,@varLogMsg          
     
                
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
