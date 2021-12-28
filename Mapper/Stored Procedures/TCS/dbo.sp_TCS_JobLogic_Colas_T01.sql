
Create Procedure stage.sp_TCS_JobLogic_Colas_T01 (
 @intClientID as int,  
 @intJobID as int,  
 @intSystemID as int,  
 @intJobRunLogID as int,  
 @intTestMode as int,  
 @intAuditMode as int,  
 @intTrackChanges as int)  
  
As Begin  
  
 /******************************************************************  
 Purpose : This Proc will run job-specific logic for the TCS feed for Colas
  
 Inputs : ClientID  
 JobID  
 TestMode  
 AuditMode  
 TrackChanges  
  
 Returns : None  
  
 Authors : Rachel Farris September 29, 2020
 History :  
 RRF-09/29/2020 - TASK0451799	 New Mapper Job for Colas
     
 Notes :  
  
 *******************************************************************/  
  
 Declare @intError int  
 Declare @varMessage varchar(255)  
 Declare @varSPName varchar(50)  
  
 Declare @varStoredProc varchar(200)  
 Declare @varLogMsg varchar(500)  
 Declare @vcRegValue varchar(255)  
        Declare @dteRunDate as datetime  
  declare @CustNumber varchar(200)  
  
 /*  
 Declare @intClientID int  
 Declare @intJobID int  
 Declare @intJobRunLogID int  
 Declare @intTestMode int  
 Declare @intAuditMode int  
 Declare @intTrackChanges int  

  
 SET @intClientID = 22144 
 SET @intJobID = 7529
 SET @intJobRunLogID = -1  
 SET @intTestMode = 1  
 SET @intAuditMode = 0  
 SET @intTrackChanges = 0  

 */  
   
 Set @varStoredProc = 'sp_TCS_JobLogic_Colas_T01'  
  
 Begin Try  
   /******************************************************************                                                                      
          Set Run Date                                                                      
          *******************************************************************/                                                                       
          SET @varLogMsg = 'Set Run Date'                                                              
                                                                      
          EXEC sp_mapGetDBRegValue @intClientID,                                                             
                   @intJobID,                                                             
                   'JobRunDate',                             
                   @vcRegValue OUTPUT                                                            
                
          IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                            
          BEGIN                                                            
                   SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                           
          END                                                  
          ELSE                                                            
          BEGIN                                                         
                   SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                                
          END  
  
   /******************************************************************                                                                      
   Get Customer Number                                                                      
 *******************************************************************/                                                                       
 SET @varLogMsg = 'Get TCS Customer Number'                                                              
                                                            
 Set @CustNumber =   
  (Select SourceExternalID from mapEmployers where mapEmployersID = @intClientID)                      
  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
    
 
  
/******************************************************************  
errors out the Colas Demo if the BS exists
 ******************************************************************/            
  SET @varLogMsg = 'ErrColasDemo'
            
	UPDATE D    
	SET D.mapErrorCode = 99  
	From DataIOTCSDemo D  
	WHERE D.mapJobID = @intJobID
      AND D.mapDirectionFlag = 0
      AND D.mapactioncode = 'Colas'
	  AND exists (select D2.Employeeid 
	                from DataIOTCSDemo D2
				   where mapJobID = @intJobID
	                 AND D2.mapDirectionFlag = 0
					 AND D2.EmployeeID = D.employeeID
					 AND D2.mapactioncode = 'BS'
					 AND D2.Maperrorcode is Null)
	     
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

	  
/******************************************************************  
 Fill Businessolver Demo from Colas when needed
 ******************************************************************/            
  SET @varLogMsg = 'UpdateDemo'
update  a
SET a.employeefirstname =  
	Case 
		When a.Employeefirstname is null
		then b.employeefirstname
		else a.employeefirstname
	end, 
a.employeelastname = 
	Case 
		When a.Employeelastname is null
		then b.employeelastname
		else a.employeelastname
	end, 
a.employeemiddlename = 
	Case 
		When a.Employeemiddlename is null
		then b.employeemiddlename
		else a.employeemiddlename
	end, 
a.StreetAddress1 = 
	Case 
		When a.StreetAddress1 is null
		then b.StreetAddress1
		else a.StreetAddress1
	end, 
a.StreetAddress2 = 
	Case 
		When a.StreetAddress2 is null
		then b.StreetAddress2
		else a.StreetAddress2
	end, 
a.City = 
	Case 
		When a.City is null
		then b.City
		else a.City
	end, 
a.ResidenceStateProvince = 
	Case 
		When a.ResidenceStateProvince is null
		then b.ResidenceStateProvince
		else a.ResidenceStateProvince
	end,
a.PostalCode = 
	Case 
		When a.PostalCode is null
		then b.PostalCode
		else a.PostalCode
	end,
a.CountryCode = 
	Case 
		When a.CountryCode is null
		then b.CountryCode
		else a.CountryCode
	end,
a.WorkStateProvince = 
	Case 
		When a.WorkStateProvince is null
		then b.WorkStateProvince
		else a.WorkStateProvince
	end,
a.DateofBirth = 
	Case 
		When a.DateofBirth is null
		then b.DateofBirth
		else a.DateofBirth
	end,
a.Gender = 
	Case 
		When a.Gender is null
		then b.Gender
		else a.Gender
	end,
a.MaritalStatus = 
	Case 
		When a.MaritalStatus is null
		then b.MaritalStatus
		else a.MaritalStatus
	end,
a.Occupation = 
	Case 
		When a.Occupation is null
		then b.Occupation
		else a.Occupation
	end,
a.HireDate = 
	Case 
		When a.HireDate is null
		then b.HireDate
		else a.HireDate
	end,
a.EmploymentTerminationDate = 
	Case 
		When a.EmploymentTerminationDate is null
		then b.EmploymentTerminationDate
		else a.EmploymentTerminationDate
	end,
a.EmploymentStatus = 
	Case 
		When a.EmploymentStatus is null
		then b.EmploymentStatus
		else a.EmploymentStatus
	end,
a.WeeklyScheduledWorkHours = 
	Case 
		When a.WeeklyScheduledWorkHours is null
		then b.WeeklyScheduledWorkHours
		else a.WeeklyScheduledWorkHours
	end,
a.DateofLastSalaryChange = 
	Case 
		When a.DateofLastSalaryChange is null
		then b.DateofLastSalaryChange
		else a.DateofLastSalaryChange
	end,
a.OriginalHireDate = 
	Case 
		When a.OriginalHireDate is null
		then b.OriginalHireDate
		else a.OriginalHireDate
	end,
a.EmployeeTaxpayerID = 
	Case 
		When a.EmployeeTaxpayerID is null
		then b.EmployeeTaxpayerID
		else a.EmployeeTaxpayerID
	end

from dataiotcsdemo a
inner join dataiotcsdemo b
   ON   b.mapjobid = @intJobID 
    AND b.maperrorcode = '99'
    AND b.mapdirectionflag = 0
    AND b.mapactioncode = 'Colas'
    AND a.employeeid = b.employeeid 
  WHERE a.mapjobid  = @intJobID  
    AND a.mapactioncode = 'BS'
    AND a.mapdirectionflag = 0
    AND a.maperrorcode is null


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 



-- /******************************************************************  
-- Removes Map Action Code from Demo
-- ******************************************************************/            
 
  SET @varLogMsg = 'Update Demo MapActionCode'
	Update DEMO
	Set DEMO.MapactionCode = Null
	From DataIOTCSDEMO DEMO  
	Where DEMO.mapJobID = @intJobID  
	  AND DEMO.mapDirectionFlag = 0  
	  AND DEMO.mapErrorCode is NULL
    
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
    Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  



 /*****************************************************************************  
 Error out Trailers and create a new one  
 ******************************************************************************/  
 Set @varLogMsg = 'Error out Trailers and Create new'  
   
 Update TRL   
  Set TRL.mapErrorCode = 99  
 From DataIOTCSTrailer TRL  
  Inner Join mapEmployers me      
     on me.mapEmployersID = @intClientID   
     WHERE TRL.mapJobID = @intJobID     
     AND TRL.mapDirectionFlag = 0    
  
  
 Insert Into DataIOTCSTrailer (  
  mapDataChangeDate,  
  mapJobID,  
  mapJobRunLogID,  
  mapDirectionFlag,  
  mapSystemID,  
  mapClientID,  
  RecordType,  
  CustomerNumber  )  
 Values (  
  GetDate (),  
  @intJobID,  
  @intJobRunLogID,  
  0,  
   @intSystemID,  
  @intClientID,  
  '99',  
 @CustNumber)  
  
  
     
 EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                  
   
    
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  
--*****    
    
 End Try  
   
 Begin Catch  
   
 --Get the SP Name from the SysObjects Table  
 Select @varSPName = Name  
 From SysObjects  
 Where ID = @@PROCID  
  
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