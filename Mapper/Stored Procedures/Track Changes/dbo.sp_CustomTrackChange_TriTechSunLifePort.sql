CREATE PROCEDURE [stage].[sp_CustomTrackChange_TriTechSunLifePort]                                                                                                                        
      (                                                                                                                        
       @intClientID    as int,                                                                                                                        
       @intJobID      as int,                                                                                                                        
       @intJobRunLogID  as int,                                                                                                                        
       @intTestMode    as int,                                                                                                                        
       @intAuditMode    as int,                                                                                                                        
       @intTrackChanges as int                                                                                                                        
      )                                                                                                                        
                                                                                                                        
                                                                                                                        
AS                                                                                                                      
                                                                                                                    
                                                                                                                   
                                                                                                                        
/******************************************************************                                                                                                                        
Purpose : Error records which were returned by dynamic mapping CBC.BenefitEligibleYN = 0
that did not have a CBC.BenefitEligibleYN = 1 in the archive.  Have to identify that CBC.BenefitEligibleYN = 0
was the only criteria that returned those records, so have to rule the other criteria out.

convert(datetime,isnull(ME.TerminationDate,'99991231')) != '99991231'
		or convert(datetime,isnull(MCEEBasicLife.[CoverageEndDate],'99991231'))	!= '99991231'
		
		                                                         
                                                                                                                        
Returns : None                                                                                                                        
                                                                                                                        
Authors : Larry Huse 4/17/18 - TASK0235089

                                                                                                          
Notes:                                                     
                                                                                                                        
*******************************************************************/                                                                                                                        
                                                                                                           
                                                                    
DECLARE @varStoredProc   varchar(200)                                                                                                             
DECLARE @varLogMsg    varchar(500)                                                                                                                        
Declare @vcRegValue   varchar(255)                                                                       
                                                                    
DECLARE @runDate DATETIME                                                                                                                        
DECLARE @varSPName  varchar(200)                                                                                                                        
DECLARE @varMessage  varchar(200)                                                                                                                        
DECLARE @iRowCount INT                                                                                                             
/*                                                                                                                   
 DECLARE @intClientID  int                                                                                                 
 DECLARE @intJobID   int                                                      
 DECLARE @intJobRunLogID  int                                                                         
 DECLARE @intTestMode  int                                                                              
 DECLARE @intAuditMode  int                                                                                                                        
 DECLARE @intTrackChanges int                                                                                           
                                                                                                                        
 SET  @intClientID  = 7006                                                                                                                       
 SET  @intJobID    = 3645                                                                    
 SET  @intJobRunLogID  = -1              
 SET @intTestMode   = 0                                                                            
 SET  @intAuditMode  = 0                                                 
 SET  @intTrackChanges = 1                                    
*/                                                                                  
                                                                 
                      
BEGIN TRY                                                                                                                  
SET @varStoredProc = object_name(@@procid)                                                                                               
      
                                   
--IF (@intTrackChanges=1)                                                                                                                        
--BEGIN                                        



SET @varLogMsg = 'Error records which were returned by dynamic mapping CBC.BenefitEligibleYN = 0 that did not have a CBC.BenefitEligibleYN = 1 in the archive'
                                                                                                            
	update bSwift
	set mapErrorCode = 99
	from DataIOGenericBSWIFT bSwift
		left join ArchiveDataIOGenericBSwift archive
			on bSwift.mapJobID = archive.mapJobID
				and bSwift.KeyField1 = archive.KeyField1
				and bSwift.KeyField2 = archive.KeyField2
				and bSwift.KeyField3 = archive.KeyField3
	where bSwift.mapjobid = @intJobID
	and bSwift.mapErrorCode is null
	and (convert(datetime,isnull(bSwift.Field42,'99991231')) = '99991231' -- ME.TerminationDate
		or convert(datetime,isnull(bSwift.Field41,'99991231'))	= '99991231') -- MCEEBasicLife.[CoverageEndDate]
	and isnull(archive.Field40,0) = 0

               
SET @iRowCount = @@ROWCOUNT                                                   
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                            

SET @varLogMsg = 'Error records which have both an annual salary and an hourly salary.  Error the hourly one.'

select KeyField1, count(*) as RecordCount
into #Duplicates
from DataIOGenericBSWIFT bSwift
where bSwift.mapjobid = @intJobID
	and bSwift.mapErrorCode is null
group by KeyField1
having count(*) > 1

update bSwift
set mapErrorCode = 98
from DataIOGenericBSWIFT bSwift
	inner join #Duplicates
		on bSwift.KeyField1 = #Duplicates.KeyField1
where bSwift.mapjobid = @intJobID
	and bSwift.mapErrorCode is null
	and bSwift.Field43 = 'hourlyRate'

SET @iRowCount = @@ROWCOUNT                                                   
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                                                                                        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                            


--END                                                
                                    
                            
                                                                         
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
 
GO
Exec Dba.StageToDbo
GO