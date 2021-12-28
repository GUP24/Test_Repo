Create Procedure stage.sp_TCS_JobLogic_Costco_Hours_Report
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
Purpose	:	This Proc will run job-specific logic for Costco - Hours Report

Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
			
Returns	:	None

Authors	:	Seamus Cunningham	01-March-2018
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
DECLARE @varTCSCustomerName varchar(255)   

/*
Declare	@intClientID		int
Declare	@intJobID			int
Declare	@intJobRunLogID		int
Declare	@intTestMode		int
Declare	@intAuditMode		int
Declare	@intTrackChanges	int

Set 	@intClientID		= 20035
SET		@intJobID 			= 5711
SET		@intJobRunLogID		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
*/

Begin Try
/*************************************************************************
Get Stored Proc Name 
*************************************************************************/     
SET @varStoredProc = OBJECT_NAME(@@PROCID)

/*************************************************************************
Get Job Run Date
*************************************************************************/           
DECLARE @dteRunDate as date = getdate()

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

SET @varLogMsg = 'TCS_CustomerNumber: ' + @varCustomerNumber    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/****************************************************************** 
 Get dw8LoadJob
*******************************************************************/ 
	Declare @dw8LoadJob as int
	Set @varLogMsg = 'Get dw8LoadJob'

	Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'dw8LoadJob', @vcRegValue Output 

	Set @dw8LoadJob = IsNull (@vcRegValue,5644)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@dw8LoadJob As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

/****************************************************************** 
 Get Record 08 Data
*******************************************************************/ 
Set @varLogMsg = 'Get Record 08 Data'

Select 
	R08.mapDataChangeDate, 
	R08.TaxpayerIdentifier,
	R08.EmployeeIdentifier,
	R08.EmployeeStatusCode

Into #R08
From dwMapRecord8ArchiveHistory R08
	
	Join (
		Select 
			Max(cast(HR08.mapDataChangeDate as DateTime)) as MaxDataChangeDate, HR08.EmployeeIdentifier 
		From	dwMapRecord8ArchiveHistory HR08
		Where	HR08.mapJobId = @dw8LoadJob
		Group by HR08.EmployeeIdentifier
	) MaxR08 
	On MaxR08.EmployeeIdentifier = R08.EmployeeIdentifier
	and MaxR08.MaxDataChangeDate = R08.mapDataChangeDate
Where	R08.mapJobId = @dw8LoadJob

Set @varLogMsg = @varLogMsg + ', Row(s): ' + convert(varchar, @@RowCount)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 


/*****************************************************
Create Varaibles for select Data by Date 
*****************************************************/
Declare @LastWeek as Date   
Declare @StartWeek as Date 

Set @LastWeek = DATEADD(wk, DATEDIFF(wk,0,@dteRunDate), 0) -- MondayOfCurrentWeek
Set @LastWeek = DATEADD(WEEK, -1, @LastWeek)  -- MondayOfLastWeek

/*****************************************************
Weekly Hours Worked Past 12 Months 
*****************************************************/
Set @varLogMsg = 'Weekly Hours Worked Past 12 Months'   

Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -52, @LastWeek), 112) 

Select 
	'Weekly Hours Worked Past 12 Months' as Description,
	EEID, 
	HoursType,
	@StartWeek as StartWeek,
	Count(EEID) as TotalWeeks,
	Sum(HoursAmount) as TotalHours, 
	Round(Sum(HoursAmount) / 52,2) as AvrageHours
into #HW12m
from carCostcoTCSHours
Where
	/*HoursBeginDate >= @StartWeek*/
	HoursEndDate >= @StartWeek
	and HoursEndDate <= @dteRunDate
	/*HoursBeginDate <= @dteRunDate*/
	and HoursType = 'HOURS WORKED'

Group by EEID, HoursType
Order by Count(EEID), HoursType

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


/*****************************************************
Weekly Hours worked Past 16 Weeks
*****************************************************/
Set @varLogMsg = 'Weekly Hours worked Past 16 Weeks' 

Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -16, @LastWeek), 112) 

Select 
	'Weekly Hours worked Past 16 Weeks'  as Description,
	EEID, 
	HoursType,
	@StartWeek as StartWeek,
	Count(EEID) as TotalWeeks,
	Sum(HoursAmount) as TotalHours, 
	Round(Sum(HoursAmount) / 16,2) as AvrageHours
	into #HW16w
from carCostcoTCSHours
Where 
	/*HoursBeginDate >= @StartWeek*/
	HoursEndDate  >= @StartWeek
	and HoursEndDate <= @dteRunDate
	and HoursType = 'HOURS WORKED'

Group by EEID, HoursType
Order by Count(EEID), HoursType

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
Weekly Hours worked Past 4 Weeks
*****************************************************/
Set @varLogMsg = 'Weekly Hours worked Past 4 Weeks' 

Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -4, @LastWeek), 112) 

Select 
	'Weekly Hours worked Past 4 Weeks' as Description,
	EEID, 
	HoursType,
	@StartWeek as StartWeek,
	Count(EEID) as TotalWeeks,
	Sum(HoursAmount) as TotalHours, 
	Round(Sum(HoursAmount) / 4,2) as AvrageHours
into #HW4w
from carCostcoTCSHours
Where 
	/*HoursBeginDate >= @StartWeek*/
	HoursEndDate  >= @StartWeek
	and HoursEndDate <= @dteRunDate
	and HoursType = 'HOURS WORKED'

Group by EEID, HoursType
Order by Count(EEID), HoursType

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
Monthly Hours worked Past 4 Months
*****************************************************/
Set @varLogMsg = 'Monthly Hours worked Past 4 Months' 
Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -16, @LastWeek), 112) 


Select 
	'Monthly Hours worked Past 4 Months' as Description,
	EEID, 
	HoursType,
	@StartWeek as StartWeek,
	Count(EEID) as TotalWeeks,
	Sum(HoursAmount) as TotalHours, 
	Round(Sum(HoursAmount) / 4,2) as AvrageHours
into #HW4m
from carCostcoTCSHours
Where 
	/*HoursBeginDate >= @StartWeek*/
	HoursEndDate  >= @StartWeek
	and HoursEndDate <= @dteRunDate
	and HoursType = 'HOURS WORKED'

Group by EEID, HoursType
Order by Count(EEID), HoursType

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
Weekly Hours Worked past 6 months / 180 days 
Calculation:   Using the hours file received bi-weekly. 
			   Take the total number of WOREKD hours in the past 6 Months files 
			   (total of 26 weeks’ worth) and divide it by 25.  
*****************************************************/
Set @varLogMsg = 'Weekly Hours Worked past 6 months' 

/*Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(DAY, -180, @LastWeek), 112) */
Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -26, @LastWeek), 112) 

Select 
	'Weekly Hours Worked past 6 months' as Description,
	EEID, 
	HoursType,
	@StartWeek as StartWeek,
	Count(EEID) as TotalWeeks,
	Sum(HoursAmount) as TotalHours, 
	Round(Sum(HoursAmount) / 25,2) as AvrageHours
into #HW6m
from carCostcoTCSHours
Where 
	/*HoursBeginDate >= @StartWeek*/
	HoursEndDate  >= @StartWeek
	and HoursEndDate <= @dteRunDate
	and HoursType = 'HOURS WORKED'

Group by EEID, HoursType
Order by Count(EEID), HoursType

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
Hours Paid in the past 12 months
*****************************************************/
Set @varLogMsg = 'Hours Paid in the past 12 months' 

Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -52, @LastWeek), 112) 

Select 
	'Hours Paid in the past 12 months' as Description,
	EEID, 
	HoursType,
	@StartWeek as StartWeek,
	Count(EEID) as TotalWeeks,
	Sum(HoursAmount) as TotalHours, 
	Round(Sum(HoursAmount) / 52 ,2) as AvrageHours
into #HP12m
from carCostcoTCSHours
Where 
	/*HoursBeginDate >= @StartWeek*/
	HoursEndDate  >= @StartWeek
	and HoursEndDate <= @dteRunDate
	and HoursType = 'HOURS PAID'

Group by EEID, HoursType
Order by Count(EEID), HoursType

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
Employment Status from the Scheduled Hours File
*****************************************************/
Set @varLogMsg = 'Employment Status from the Scheduled Hours File' 

Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -52, @LastWeek), 112) 

Select Distinct
	'Employment Status from the Scheduled Hours File' as Description,
	SH.EEID, 
	SH.EmploymentStatus,
	SH.EEFirstName,	
	SH.EELastName

into #EmpStatus
from carCostcoSCHHours SH
	join (
		Select EEID, Max(HoursBeginDate) as MostRecent 
		From carCostcoSCHHours 
		Group by EEID
	) SH2

	On SH.EEID = SH2.EEID 
	and SH.HoursBeginDate = SH2.MostRecent

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/*****************************************************
Employment Status from the Worked Paid Hours File (No Scheduled Hours)
*****************************************************/
Select Distinct
	WH.Keyfield1 as EEID,
	Max(WH.HoursBeginDate) as HoursBeginDate

Into #NoScheduledHours
from carCostcoTCSHours WH

Left Join #EmpStatus SH
	On WH.Keyfield1 = SH.EEID 

where SH.EEID is null
and WH.Keyfield3 = 'WRK'
Group by WH.Keyfield1


Insert into #EmpStatus
(
	Description,
	EEID,
	EmploymentStatus,
	EEFirstName,
	EELastName
)

Select Distinct
	'Employment Status from the Worked Hours File' as Description,
	WH.EEID,
	#R08.EmployeeStatusCode as EmploymentStatus,
	WH.EEFirstName,
	WH.EELastName

from carCostcoTCSHours WH

Left Join #R08
	On #R08.EmployeeIdentifier = WH.EEID

Join #NoScheduledHours NSH
	on NSH.EEID = WH.Keyfield1 
	and NSH.HoursBeginDate = WH.Keyfield2
	and WH.Keyfield3 = 'WRK'

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
Employment Status from the Scheduled Hours File
*****************************************************/
Set @varLogMsg = 'Weekly Hours Scheduled Past 12 Months' 

Set @StartWeek = CONVERT(VARCHAR(10), DATEADD(WEEK, -52, @LastWeek), 112) 

Select 
	'Weekly Hours Scheduled Past 12 Months' as Description,
	EEID, 
	HoursType,
	@StartWeek as StartWeek,
	Count(EEID) as TotalWeeks,
	Sum(HoursAmount) as TotalHours, 
	Round(Sum(HoursAmount) / Count(EEID), 2) as AvrageHours
into #HS12m
from carCostcoSCHHours
Where
	HoursBeginDate >= @StartWeek
	and HoursBeginDate <= @dteRunDate
	and isnull(HoursAmount,0) > 0 
	--and HoursType = 'HOURS WORKED'

Group by EEID, HoursType
Order by Count(EEID), HoursType

Set @varLogMsg = @varLogMsg + ', Start Week: ' + convert(varchar, @StartWeek, 112) + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
INSERT Hours Report Header into DataIOGenericWTW
*****************************************************/
Set @varLogMsg = 'INSERT Hours Report Header into DataIOGenericWTW' 

INSERT INTO DataIOGenericWTW (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4
)

Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'H',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode

	@varCustomerNumber,								-- KeyField1
	'H',											-- KeyField2
	'1',											-- KeyField3
	
	'Hours File Run Date:',
	REPLACE(CONVERT (CHAR(10), @dteRunDate, 101),'/',''),
	Null,
	Null

union

Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'H',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode

	@varCustomerNumber,								-- KeyField1
	'H',											-- KeyField2
	'2',											-- KeyField3
	
	'Weekly file Scheduled Hours through date:',
	REPLACE(CONVERT (CHAR(10), (Select Max(HoursBeginDate) From carCostcoSCHHours), 101),'/',''),
	Null,
	Null

union

Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'H',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode

	@varCustomerNumber,								-- KeyField1
	'H',											-- KeyField2
	'3',											-- KeyField3
	
	'Bi-Weekly file Worked/Paid Hours through date:  ',
	REPLACE(CONVERT (CHAR(10), (Select Max(HoursEndDate) From carCostcoTCSHours ), 101),'/',''),
	Null,
	Null
	
Set @varLogMsg = @varLogMsg + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
/*****************************************************
INSERT Hours ROW Headings into DataIOGenericWTW
*****************************************************/
Set @varLogMsg = 'INSERT Hours Report Header into DataIOGenericWTW' 

INSERT INTO DataIOGenericWTW (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	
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
	Field13,
	Field14,
	Field15
)

Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'H',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode

	@varCustomerNumber,								-- KeyField1
	'H',											-- KeyField2
	'4',											-- KeyField3
	
	'Employee SSN',
	'Employee ID',
	'Employee First Name',
	'Employee Last Name',
	'Employment Status',

	'Average Weekly Hours Worked Past 12 Months',
	'Average Weekly Hours worked Past 16 Weeks',
	'Average Weekly Hours worked Past 4 Weeks',

	'Monthly Average Hours worked Past 4 Months',
	'Average Weekly Hours Worked past 6 months',
	
	'Total Hours Paid in the past 12 months',
	'Total Hours Worked in the past 12 months',

	'Average Scheduled Weekly hours over the past 12 months',
	'Average Weekly Hours Paid Past 12 Months',
	'Higher Hours between Weekly Paid vs Weekly Scheduled' 

Set @varLogMsg = @varLogMsg + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
INSERT Hours Report Data into DataIOGenericWTW
*****************************************************/
Set @varLogMsg = 'INSERT Hours Report Data into DataIOGenericWTW' 

INSERT INTO DataIOGenericWTW (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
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
	Field13,
	Field14,
	Field15
)

Select Distinct
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'D',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode

	@varCustomerNumber,								-- KeyField1
	ES.EEID,										-- KeyField2
	3,												-- KeyField3

	#R08.TaxpayerIdentifier as 'Employee SSN',
	ES.EEID,
	ES.EEFirstName as 'Employee First name',
	ES.EELastName  as 'Employee Last name',
	ES.EmploymentStatus,

	CAST (isnull(#HW12m.AvrageHours,0.00) AS decimal (15,2)) as 'Average Weekly Hours Worked Past 12 Months',
	CAST (isnull(#HW16w.AvrageHours,0.00) AS decimal (15,2)) as 'Average Weekly Hours worked Past 16 Weeks',
	CAST (isnull(#HW4w.AvrageHours,0.00) AS decimal (15,2))  as 'Average Weekly Hours worked Past 4 Weeks',
	CAST (isnull(#HW4m.AvrageHours,0.00) AS decimal (15,2))  as 'Monthly Average Hours worked Past 4 Months',
	CAST (isnull(#HW6m.AvrageHours,0.00) AS decimal (15,2))  as 'Average Weekly Hours Worked past 6 months',
	
	CAST (isnull(#HP12m.TotalHours,0.00)  AS decimal (15,2)) as 'Total Hours Paid in the past 12 months',
	CAST (isnull(#HW12m.TotalHours,0.00)  AS decimal (15,2)) as 'Total Hours Worked in the past 12 months',

	CAST (isnull(#HS12m.AvrageHours,0.00)  AS decimal (15,2)) as 'Average Scheduled Weekly hours over the past 12 Months',
		               	   
	CAST (isnull(#HP12m.AvrageHours,0.00)  AS decimal (15,2)) as 'Average Weekly Hours Paid Past 12 Months',

	Case When  isnull(#HS12m.AvrageHours,0) > isnull(#HP12m.AvrageHours,0) Then 'Scheduled'
		 When  isnull(#HP12m.AvrageHours,0) > isnull(#HS12m.AvrageHours,0) Then 'Paid'
		 when isnull( #HP12m.AvrageHours,'') = '' and isnull( #HS12m.AvrageHours,'') = '' Then null
	Else 'Same weekly average' End as 'Higher Hours between Weekly Paid vs Weekly Scheduled' 

From #EmpStatus ES

	Left Join #HW12m 
	On #HW12m.EEID = ES.EEID

	Left Join #HW16w 
	On #HW16w.EEID = ES.EEID
	
	Left Join #HW4w 
	On #HW4w.EEID = ES.EEID
	
	Left Join #HW4m 
	On #HW4m.EEID = ES.EEID
		
	Left Join #HW6m 
	On #HW6m.EEID = ES.EEID
			
	Left Join #HP12m 
	On #HP12m.EEID = ES.EEID

	Left Join #HS12m 
	On #HS12m.EEID = ES.EEID

	Left Join #R08
	On #R08.EmployeeIdentifier = ES.EEID
	
	--Left Join #HP12m 
	--On #HP12m.EEID = ES.EEID
	
Order by ES.EEID

Set @varLogMsg = @varLogMsg + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*****************************************************
INSERT Hours Report Trailer into DataIOGenericWTW
*****************************************************/
Set @varLogMsg = 'INSERT Hours Report Trailer into DataIOGenericWTW' 

INSERT INTO DataIOGenericWTW (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2
)

Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'T',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode

	@varCustomerNumber,								-- KeyField1
	'T',											-- KeyField2
	4 ,												-- KeyField3
	
	'T',
	(Select Count(*) From DataIOGenericWTW where mapJobID = @intJobID and mapRecordType = 'D' and mapErrorCode is null)

Set @varLogMsg = @varLogMsg + ', Row(s): ' + convert(varchar, @@RowCount)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


/*****************************************************
Clean up Temp Tables 
*****************************************************/
	Drop Table  #EmpStatus
	Drop Table  #HW12m
	Drop Table  #HW16w
	Drop Table  #HW4w
	Drop Table  #HW4m
	Drop Table  #HW6m
	Drop Table  #HP12m
	Drop Table  #HS12m
	Drop Table	#R08

End Try

Begin Catch
	Select @varSPName = OBJECT_NAME(@@PROCID)
		 
	-- Store the Error Message in the var 
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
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
