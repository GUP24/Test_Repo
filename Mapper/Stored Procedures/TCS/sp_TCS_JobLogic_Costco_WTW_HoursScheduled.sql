Create Procedure [dbo].[sp_TCS_JobLogic_Costco_WTW_HoursScheduled]
(
	@intClientID		as int,
	@intJobID			as int,
	@intSystemID		as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)
As
Begin
/******************************************************************
Purpose	:	This Proc will run job-specific logic for Costco - Willis Towers Watson TCS 5640 (Hours Scheduled) 

Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
			
Returns	:	None

Authors	:	Seamus Cunningham	21-January-2017
History	:	
Notes	:		
*******************************************************************/

DECLARE @intError			int 
DECLARE @varMessage			varchar(255)  
DECLARE @vcRegValue			varchar(255)  
DECLARE @varLogMsg			varchar(255)
DECLARE @varStoredProc		varchar(200)  
DECLARE @varSPName			varchar(200)       
DECLARE @varCustomerNumber	varchar(255)   


/*
Declare	@intClientID		int = 20035
Declare	@intJobID			int = 5640
Declare	@intJobRunLogID		int = -1
Declare	@intTestMode		int = 1
Declare	@intAuditMode		int = 0
Declare	@intTrackChanges	int = 0
*/

Begin Try
/*************************************************************************
Get Stored Proc Name 
*************************************************************************/     
SET @varStoredProc = OBJECT_NAME(@@PROCID)       
SET @varSPName = @varStoredProc

/*************************************************************************
Get Job Run Date
*************************************************************************/           
Declare @dteRunDate as date = getdate()
            
Set @varLogMsg = 'Set Run Date: '                                                                                                       
                    
Exec sp_mapGetDBRegValue @intClientID,                                         
      @intJobID,                                                                                                       
	  'JobRunDate',                                                                               
      @vcRegValue OUTPUT                                                                                                      
                                                
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)    
Begin                                                            
 Set @dteRunDate = GetDate()                                                                                                      
End                                                                                                      
Else                                                                                            
Begin                                    
 Set @dteRunDate = Convert (DateTime, @vcRegValue)                                                                                                      
End                                                                                   
                                                    
SET @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + convert(varchar, @dteRunDate, 112)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Get TCS_CustomerNumber From Job Reg
*************************************************************************/              
EXEC sp_mapGetDBRegValue @intClientID,@intJobID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT      

SET @varLogMsg = 'Get TCS_CustomerNumber: ' + @varCustomerNumber    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/*****************************************************
52 Weeks, (Valid StartDates)  
*****************************************************/
SET @varLogMsg = 'Build TempTable with 52 Weeks, (Valid StartDates)'  

Declare @LastWeek as Date   
Declare @StartWeek as Date 

Set @LastWeek = DATEADD(wk, DATEDIFF(wk,0,@dteRunDate), 0) -- MondayOfCurrentWeek
Set @LastWeek = DATEADD(WEEK, -1, @LastWeek)  -- MondayOfLastWeek
Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -52, @LastWeek), 112) 

SET @varLogMsg = @varLogMsg
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************
Get Delete Data After Week From Job Reg (Default if Null = 60)
This will be used to stop the config table getting too big 
*************************************************************************/  
Declare @DeleteDataAfterWeek as int

EXEC sp_mapGetDBRegValue @intClientID,@intJobID, 'DeleteDataAfterWeek',@vcRegValue OUTPUT     
Set @DeleteDataAfterWeek = (cast(isNull(@vcRegValue, 60) as int) * -1)

SET @varLogMsg = 'Get Delete Data After Week : ' + Cast( @DeleteDataAfterWeek as varchar(255) )   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/*****************************************************
Delete data from carTable  
*****************************************************/
SET @varLogMsg = 'Delete data from carTable '  

Declare @DeleteAfterWeek as VARCHAR(10)
Set @DeleteAfterWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, @DeleteDataAfterWeek, @LastWeek), 112) 

Delete from carCostcoSCHHours Where Keyfield2 < @DeleteAfterWeek and MapJobID = @intJobID

SET @varLogMsg = @varLogMsg  + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************
Store Incomming Data in TempTable 
*************************************/
SET @varLogMsg = 'Store Incomming Data in TempTable'  

Select Distinct  
	Di.Field2				as Keyfield1 ,

	SUBSTRING(Di.Field1, 5, 4) 
	+ SUBSTRING(Di.Field1, 1, 2) 
	+ SUBSTRING(Di.Field1, 3, 2)
							as Keyfield2 ,

	'SCHED'					as Keyfield3 ,

	@intJobID				as MapJobID, 
	@varCustomerNumber		as TCS_CustomerNumber,  

	Di.Field2				as EmployeeID ,
	Di.Field3				as FirstName	,	
	Di.Field4				as LastName ,
	
	Case	when Di.Field5 = 1 then 'Active'
			when Di.Field5 = 2 then 'Inactive'
			when Di.Field5 = 3 then 'Terminated'
			Else Di.Field5 End

							as EmploymentStatus,	
	
	'SCHED'					as HoursType,
	'Scheduled Hours'		as HoursDescription,

	SUBSTRING(Di.Field1, 5, 4) 
	+ SUBSTRING(Di.Field1, 1, 2) 
	+ SUBSTRING(Di.Field1, 3, 2)
							as HoursBeginDate, 

	Di.Field6				as HoursAmount 
	
into #TempDataIn_5640 
from  DataINGeneric Di

where 
	Di.mapJobsID = @intJobID
	and Di.Field1 is not Null 
	and Di.Field3 is not null
	and CAST(CONVERT(DATETIME, (SUBSTRING(Di.Field1, 5, 4) + '-' + SUBSTRING(Di.Field1, 1, 2) + '-' + SUBSTRING(Di.Field1, 3, 2)), 101) AS DATE)  >= @StartWeek

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


--/*************************************
--Store Incomming Data in DataIOTable  
--*************************************/
--SET @varLogMsg = 'Store Incomming Data in DataIOTable'  

--INSERT INTO DataIOGenericWTW (
--	mapJobID,
--	mapJobRunLogID,
--	mapDirectionFlag,
--	mapSystemID,
--	mapClientID,
--	mapRecordType,
--	mapActionCode,
--	mapErrorCode,
--	KeyField1,
--	KeyField2,
--	KeyField3,

--	Field1,
--	Field2,
--	Field3,
--	Field4,
--	Field5,
--	Field6,
--	Field7,
--	Field8,
--	Field9,
--	Field20
--)
--Select

--	@intJobID,										-- mapJobID
--	@intJobRunLogID,								-- mapJobRunLogID
--	0,												-- mapDirectionFlag
--	@intSystemID,									-- mapSystemID
--	@intClientID,									-- mapClientID
--	'D',											-- mapRecordType
--	NULL,											-- mapActionCode
--	NULL,											-- mapErrorCode

--	Di.Field2				as Keyfield1 ,

--	SUBSTRING(Di.Field1, 5, 4) 
--	+ SUBSTRING(Di.Field1, 1, 2) 
--	+ SUBSTRING(Di.Field1, 3, 2)
--							as Keyfield2 ,

--	'SCHED'					as Keyfield3 ,

--	@varCustomerNumber		as TCS_CustomerNumber,  

--	Di.Field2				as EmployeeID ,
--	Di.Field3				as FirstName	,	
--	Di.Field4				as LastName ,

	
--	Case	when Di.Field5 = 1 then 'Active'
--			when Di.Field5 = 2 then 'Inactive'
--			when Di.Field5 = 3 then 'Terminated'
--			Else Di.Field5 End
			
--							as EmploymentStatus,	
	
--	'SCHED'					as HoursType,
--	'Scheduled Hours'		as HoursDescription,

--	SUBSTRING(Di.Field1, 5, 4) 
--	+ SUBSTRING(Di.Field1, 1, 2) 
--	+ SUBSTRING(Di.Field1, 3, 2)
--							as HoursBeginDate, 

--	Di.Field6				as HoursAmount, 
	
--	FLL.Filename


--from  DataINGeneric Di
	
--	Left Join mapFileLoadLocations FLL
--	On FLL.mapJobsID = @intJobID

--where 
--	Di.mapJobsID = @intJobID
--	and Di.Field1 is not Null 
--	and Di.Field3 is not null

--SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
--EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************
Update Existing Records in carTable
*************************************/
SET @varLogMsg = 'Update Existing Records in carTable'  

Update Car
Set 
	Car.HoursAmount = Dat.HoursAmount,
	Car.EmploymentStatus = Dat.EmploymentStatus,
	Car.EEFirstName = Dat.FirstName,
	Car.EELastName = Dat.LastName
From 
	carCostcoSCHHours Car
	
	Inner Join #TempDataIn_5640 Dat on 
		Dat.Keyfield1 = Car.Keyfield1 and			-- EEID
		Dat.Keyfield2 = Car.Keyfield2 and			-- HoursBeginDate
		Dat.Keyfield3 = Car.Keyfield3 and 			-- HoursType
		Car.MapJobID  = @intJobID

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************
Insert New Records into carTable
*************************************/
SET @varLogMsg = 'Insert New Records into carTable'  

INSERT INTO carCostcoSCHHours 
(
			Car.Keyfield1,
			Car.Keyfield2,
			Car.KeyField3,
			Car.MapJobID,	
			Car.TCS_CustomerNumber,
			Car.EEID,
			Car.HoursType,
			Car.HoursAmount,
			Car.HoursBeginDate,
			Car.EmploymentStatus,
			Car.EEFirstName,
			Car.EELastName
)
Select 
	Dat.Keyfield1,
	Dat.Keyfield2,
	Dat.KeyField3,
	Dat.MapJobID,	
	Dat.TCS_CustomerNumber,
	Dat.EmployeeID,
	Dat.HoursType,
	Dat.HoursAmount,
	Dat.HoursBeginDate,
	Dat.EmploymentStatus,
	Dat.FirstName,
	Dat.LastName

from #TempDataIn_5640 Dat

	Left Join carCostcoSCHHours Car on 
		Dat.Keyfield1 = Car.Keyfield1 and			-- EEID
		Dat.Keyfield2 = Car.Keyfield2 and			-- HoursBeginDate
		Dat.Keyfield3 = Car.Keyfield3 and	 			-- HoursType
		Car.MapJobID  = @intJobID
Where 
	
	Car.Keyfield1 is Null


SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************
Clean Up Temp Tables
*************************************/
Drop table #TempDataIn_5640

End Try

Begin Catch
	Select @varSPName = OBJECT_NAME(@@PROCID)
		 
	-- Store the Error Message in the var 
	Select @varMessage =  'Error Number is:' + Cast(ERROR_NUMBER() as varchar) 
						+ ';Error Message is: ' + ERROR_MESSAGE() 
						+ ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
	/************************************************************************* 
	Log Error and Conclude Job Logging to mapDataProcessorMonitor 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
	RaisError(@varMessage, 16, 1) 
End Catch
End

go
dba.stagetodbo
go
