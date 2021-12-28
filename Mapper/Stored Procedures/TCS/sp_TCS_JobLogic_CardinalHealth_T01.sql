Create Procedure [dbo].[sp_TCS_JobLogic_CardinalHealth_T01] (      
 @intClientID as int,      
 @intJobID as int,      
 @intSystemID as int,      
 @intJobRunLogID as int,      
 @intTestMode as int,      
 @intAuditMode as int,      
 @intTrackChanges as int)      
      
As Begin      
      
 /******************************************************************      
 Purpose : This Proc will run job-specific logic for the TCS feed for CardinalHealth      
      
 Inputs : ClientID      
 JobID      
 TestMode      
 AuditMode      
 TrackChanges      
      
 Returns : None      
      
 Authors : Jay Buckley September 8, 2015 QC#203687      
      
 History : Jay Buckley January 27, 2016 default PolicyEligibilityGroupClass      
    to 0001 for Product 0008 & 0045    
   Jay Buckley May 16, 2016 added Policy update using Job Data Config    
   Jay Buckley May 31, 2016 changed Division update to update per Product using  
    specific Division from DataConfig. 
   Jay Buckley August 15, 2016 added update to Earnings Period to default to MO for product 0015
         
 Notes :      
      
 *******************************************************************/      
      
 Declare @intError int      
 Declare @varMessage varchar(255)      
 Declare @varSPName varchar(50)      
      
 Declare @varStoredProc varchar(200)      
 Declare @varLogMsg varchar(500)      
 Declare @vcRegValue varchar(255)      
      
 /*      
 Declare @intClientID int      
 Declare @intJobID int      
 Declare @intJobRunLogID int      
 Declare @intTestMode int      
 Declare @intAuditMode int      
 Declare @intTrackChanges int      
      
 SET @intClientID = 22074      
 SET @intJobID = 4110      
 SET @intJobRunLogID = -1      
 SET @intTestMode = 1      
 SET @intAuditMode = 0      
 SET @intTrackChanges = 0      
 */      
       
 Set @varStoredProc = 'sp_TCS_JobLogic_CardinalHealth_T01'      
      
 Begin Try      
       
 /******************************************************************                
   Deafult Division to '0999' on all records      
 ******************************************************************/                
 SET @varLogMsg = 'Default Coverage - Division'                
                  
 UPDATE COV      
  Set COV.Division = '0999',    
  COV.Policy = '00999999'               --JB20160516      
        
 FROM DataIOTCSCoverage COV      
        
 WHERE COV.mapJobID = @intJobID      
  AND COV.mapDirectionFlag = 0      
           
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
    
 /******************************************************************                
   Update Coverage to Division from DataConfig      
 ******************************************************************/                
 SET @varLogMsg = 'Update Coverage - Division'                
                  
 UPDATE COV      
---  Set COV.Division = DCCH.Field3,   
 Set COV.Division = Case  
 When COV.Product = DCCH.Field4             --JB20160531  
   Then DCCH.Field3       --JB20160531  
  When COV.Product = DCCH.Field7            --JB20160531  
   Then DCCH.Field6       --JB20160531  
  When COV.Product = DCCH.Field10           --JB20160531  
   Then DCCH.Field9       --JB20160531  
    End,         --JB20160531  
   
 COV.Policy = Case       --JB20160516    
  When COV.Product = DCCH.Field4            --JB20160516    
   Then DCCH.Field5       --JB20160516    
  When COV.Product = DCCH.Field7            --JB20160516    
   Then DCCH.Field8       --JB20160516    
  When COV.Product = DCCH.Field10           --JB20160516    
   Then DCCH.Field11      --JB20160516    
    End          --JB20160516    
        
 FROM DataIOTCSCoverage COV      
  Inner JOIN DataIOTCSDemo Demo      
   On Demo.mapJobID = @intJobID      
    AND Demo.mapDirectionFlag = 0      
    And Substring(Demo.EmployeeID, 7, 6) = COV.EmployeeID      
  Inner JOIN mapJobDataConfig DCCH      
   On DCCH.mapJobID = @intJobID      
    AND DCCH.ActiveConfiguration = 1      
    And DCCH.Field1 = Substring(Demo.EmployeeID, 1, 5)      
        
 WHERE COV.mapJobID = @intJobID      
  AND COV.mapDirectionFlag = 0      
  AND Substring(Demo.EmployeeID, 6, 1) = ' '      
           
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
       
 /******************************************************************                
   Update Coverage to default PEG to 001 for polcies 409883 & 409884      
    and Product 0008 & 0045      
 ******************************************************************/                
 SET @varLogMsg = 'Update Coverage - PEG'                
                   
 UPDATE COV      
  Set COV.PolicyEligibilityGroupClass = '001'      
        
 FROM DataIOTCSCoverage COV      
         
 WHERE COV.mapJobID = @intJobID      
  AND COV.mapDirectionFlag = 0      
  AND (Policy in ('00409883','00409884') or   --- Jay 1/27/16 modified      
   Product in ('0008', '0045'))    --- Jay 1/27/16 added      
            
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
 
  /******************************************************************  ---Jay 08/15/2016              
    Update Coverage to default Earnings Period to MO for LTD
  ******************************************************************/
   SET @varLogMsg = 'Update Coverage - Earnings Period'                
                     
   UPDATE COV1      
    Set COV1.EarningsPeriod = 'MO '      
          
   FROM DataIOTCSCoverage COV1
             
   WHERE COV1.mapJobID = @intJobID      
    AND COV1.mapDirectionFlag = 0      
    AND COV1.Product = '0015'        
              
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
       
 /******************************************************************                
   Update Demo to reomve the location code.      
 *******************************************************************/                
 SET @varLogMsg = 'Update Demo - EmployeeID'                
                 
 UPDATE DEMO      
  Set DEMO.EmployeeID = Substring(DEMO.EmployeeID,7,Len(DEMO.EmployeeID) - 6)      
          
 FROM DataIOTCSDemo DEMO      
         
 WHERE DEMO.mapJobID = @intJobID      
  AND DEMO.mapDirectionFlag = 0      
  AND Substring(DEMO.EmployeeID, 6, 1) = ' '      
  And Len (DEMO.EmployeeID) > 6
          
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
        
 /******************************************************************                
   Update Coverage when Division is NULL      
 ******************************************************************/                
 SET @varLogMsg = 'Update Coverage - EmployeeID'                
                  
 UPDATE COV      
  Set COV.Division = '0999'      
          
 FROM DataIOTCSCoverage COV      
         
 WHERE COV.mapJobID = @intJobID      
  AND COV.mapDirectionFlag = 0      
  AND COV.Division is NULL      
          
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
       
 /******************************************************************                
   Update Coverage to reomve the location code.      
 ******************************************************************/                
 SET @varLogMsg = 'Update Coverage - EmployeeID'                
                  
 UPDATE COV      
  Set COV.EmployeeID = Substring(COV.EmployeeID,7,Len(COV.EmployeeID) - 6)      
         
 FROM DataIOTCSCoverage COV      
        
 WHERE COV.mapJobID = @intJobID      
  AND COV.mapDirectionFlag = 0      
  AND Substring(COV.EmployeeID, 6, 1) = ' '      
  And Len (COV.EmployeeID) > 6
          
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
       
 /******************************************************************                
   Update FMLA1 to reomve the location code.      
 ******************************************************************/                
 SET @varLogMsg = 'Update FMLA1 - EmployeeID'                
                 
 UPDATE FMLA1      
  Set FMLA1.EmployeeID = Substring(FMLA1.EmployeeID,7,Len(FMLA1.EmployeeID) - 6)      
         
 FROM DataIOTCSFMLA1 FMLA1      
        
 WHERE FMLA1.mapJobID = @intJobID      
  AND FMLA1.mapDirectionFlag = 0      
  AND Substring(FMLA1.EmployeeID, 6, 1) = ' '      
  And Len (FMLA1.EmployeeID) > 6
         
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
       
 /******************************************************************                
   Update FMLA2 to reomve the location code.      
 ******************************************************************/                
 SET @varLogMsg = 'Update FMLA2 - EmployeeID'                
                 
 UPDATE FMLA2      
  Set FMLA2.EmployeeID = Substring(FMLA2.EmployeeID,7,Len(FMLA2.EmployeeID) - 6)      
         
 FROM DataIOTCSFMLA2 FMLA2      
        
 WHERE FMLA2.mapJobID = @intJobID      
  AND FMLA2.mapDirectionFlag = 0      
  AND Substring(FMLA2.EmployeeID, 6, 1) = ' '      
  And Len (FMLA2.EmployeeID) > 6
         
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
       
 End Try      
       
 Begin Catch      
       
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 Select @varMessage =      
 Case @intError      
  When 10 Then 'Error at ' + @varLogMsg      
  Else 'General Error at #' + Cast(@intError as varchar)      
 End      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
      
 /*************************************************************************      
 Log Error and Conclude Job Logging to mapDataProcessorMonitor      
 *************************************************************************/      
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0      
 RaisError (@varMessage, 16, 1)      
      
 End Catch    
       
 End  

go
dba.stagetodbo
go
