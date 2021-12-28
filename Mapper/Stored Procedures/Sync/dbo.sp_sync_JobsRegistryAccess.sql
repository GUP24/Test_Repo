Create Procedure stage.sp_sync_JobsRegistryAccess (@intJobsID int)    
    
As Begin    
    
 /******************************************************************    
 Purpose : This Proc will retrieve the JobsRegistryAccess table    
    
 Inputs : JobID    
    
 Returns : None    
    
 Authors : Sean Macklin    
      
 History:  17/Sept/2014 - Seamus Cunningham    
    
 Notes:  QC:196539 - Change how Jobs Registry Access works in Mapper          
  Need to set Registry Access up so that is can be configured from within Mapper Developer Edition   
    
 Sample:    
  Declare @intJobsID int = 3480    
  exec sp_sync_JobsRegistryAccess @intJobsID    
     
 -- EXEC DBA.StageToDBO    
 *******************************************************************/    
    
 Declare @intError int        
 Declare @varMessage varchar(255)        
 Declare @varSPName varchar(50)        
      
SELECT       
 JRA.mapInterfaceTypeID,      
 JRA.KeyValue,      
 JRA.AccessFromBA,    
 JRA.DataChangeDate,    
 JRA.AuditLogonID    
     
FROM 
	mapJobsRegistryAccess2 JRA               
	INNER JOIN mapJobs J 
		ON JRA.mapInterfaceTypeID = J.mapInterfaceTypeID                     
		AND J.mapJobsID = @intJobsID  
     
 If @@ERROR != 0    
  Begin    
   Set @intError = 1    
   Goto ERRORHANDLER    
  End    
    
 Return    
      
 ErrorHandler:    
 --Get the SP Name    
SELECT @varSPName = OBJECT_NAME(@@PROCID)


    
 -- Store the Error Message in the var    
 Select @varMessage = Case @intError    
       When 1 Then 'Error There was a Problem Truncating the BAFF Tables'    
       When 2 Then 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'    
       End    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
 RaisError(@varMessage, 16, 1)    
    
 Return    
End 

go
dba.stagetodbo
go
