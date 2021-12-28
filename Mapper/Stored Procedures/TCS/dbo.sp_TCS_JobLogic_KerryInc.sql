Create Procedure stage.sp_TCS_JobLogic_KerryInc                    
      (                        
       @intClientID  as int,                        
       @intJobID   as int,                        
       @intSystemID  as int,                        
       @intJobRunLogID  as int,                        
       @intTestMode  as int,                        
       @intAuditMode  as int,                        
       @intTrackChanges as int                        
      )                        
                        
                        
As                        
Begin                        
                        
/******************************************************************                        
Purpose : This Proc will run job-specific logic for Kerry Inc                        
                        
Inputs : ClientID                        
   JobID                        
   TestMode                        
   AuditMode                        
   TrackChanges                        
                          
Returns : None                        
                        
Authors : Larry Huse 12/17/2020               
                        
History : Jay Buckley 11/2/2021 TASK0557380 update EEID on TCS tables to be an EEID
			FIle 2 from the client Kerry, will be used to get the EEID for the SSN
			and update each TCS table.
                          
Notes :                       
                        
*******************************************************************/                        
     
Declare @intError    int                        
Declare @varMessage    varchar(255)                        
Declare @varSPName    varchar(50)                        
                        
Declare @varStoredProc   varchar(200)                        
Declare @varLogMsg    varchar(500)                        
Declare @vcRegValue    varchar(255)                          
Declare @RunDate    datetime                        
Declare @key     varchar(30)                          
Declare @intArchiveLoadLogID int    

/*                        
 Declare @intClientID  int                        
 Declare @intJobID   int                        
 Declare @intJobRunLogID  int                        
 Declare @intTestMode  int                        
 Declare @intAuditMode  int                        
 Declare @intTrackChanges int                        
                        
 Set  @intClientID  = 20015                        
 SET  @intJobID    = 1766                        
 SET  @intJobRunLogID  = -1                        
 SET  @intTestMode   = 1                        
 SET  @intAuditMode  = 0                        
 SET  @intTrackChanges = 0                        
*/                        
                        
                        
Set @varStoredProc = object_name(@@procid)                        

select EmployeeID, 
	HireDate, 
	convert(int,datediff(dd,HireDate,getdate())) as HireDays,
	convert(bit,null) as HireDateLessThan90Days,
	convert(bit,null) as HireDateGreaterThan90DaysAndLessThan1Year,
	convert(bit,null) as HireDateGreaterThan1YearAndLessThan2Years,
	convert(bit,null) as HireDateGreaterThan2YearsAndLessThan5Years,
	convert(bit,null) as HireDateGreaterThan5Years,
	convert(bit,null) as HireDateGreaterThan90DaysAndLessThan12Years,
	convert(bit,null) as HireDateGreaterThan12Years,
	convert(bit,null) as HireDateGreaterThan91Days
into #HireDayDetails
from dataiotcsdemo
where mapjobid = @intJobID

CREATE NONCLUSTERED INDEX ix_HireDayDetails_EmployeeID_Multiples
ON #HireDayDetails  ([EmployeeID])
INCLUDE ([HireDateLessThan90Days],[HireDateGreaterThan90DaysAndLessThan1Year],[HireDateGreaterThan1YearAndLessThan2Years],[HireDateGreaterThan2YearsAndLessThan5Years],[HireDateGreaterThan5Years],[HireDateGreaterThan90DaysAndLessThan12Years],[HireDateGreaterThan12Years],[HireDateGreaterThan91Days])


update #HireDayDetails
set HireDateLessThan90Days = 1
where HireDays <= 90

update #HireDayDetails
set HireDateGreaterThan91Days = 1
where HireDays >= 91

update #HireDayDetails
set HireDateGreaterThan90DaysAndLessThan1Year = 1
where HireDays >= 91
and HireDays < 365

update #HireDayDetails
set HireDateGreaterThan1YearAndLessThan2Years = 1
where HireDays >= 365
and HireDays < 365 * 2

update #HireDayDetails
set HireDateGreaterThan2YearsAndLessThan5Years = 1
where HireDays >= 365 * 2
and HireDays < 365 * 5

update #HireDayDetails
set HireDateGreaterThan5Years = 1
where HireDays >= 365 * 5

update #HireDayDetails
set HireDateGreaterThan90DaysAndLessThan12Years = 1
where HireDays >= 91
and HireDays < 365 * 12

update #HireDayDetails
set HireDateGreaterThan12Years = 1
where HireDays >= 365 * 12

update DataIOTCSCoverage
set PolicyEligibilityGroupClass = mapJobDataConfig.Field11
from DataIOTCSCoverage
	inner join #HireDayDetails
		on DataIOTCSCoverage.EmployeeID = #HireDayDetails.EmployeeID
	inner join mapJobDataConfig
		on mapJobDataConfig.mapJobID = DataIOTCSCoverage.mapJobID
			and ActiveConfiguration = 1
			and DataIOTCSCoverage.Division = mapJobDataConfig.Field1
			and mapJobDataConfig.Field2 is null
			and (
					(
						mapJobDataConfig.Field3 = 1
							and #HireDayDetails.HireDateLessThan90Days = 1
					)
					or
					(
						mapJobDataConfig.Field4 = 1
							and #HireDayDetails.HireDateGreaterThan90DaysAndLessThan1Year = 1
					)
					or
					(
						mapJobDataConfig.Field5 = 1
							and #HireDayDetails.HireDateGreaterThan1YearAndLessThan2Years = 1
					)
					or
					(
						mapJobDataConfig.Field6 = 1
							and #HireDayDetails.HireDateGreaterThan2YearsAndLessThan5Years = 1
					)
					or
					(
						mapJobDataConfig.Field7 = 1
							and #HireDayDetails.HireDateGreaterThan5Years = 1
					)
					or
					(
						mapJobDataConfig.Field8 = 1
							and #HireDayDetails.HireDateGreaterThan90DaysAndLessThan12Years = 1
					)
					or
					(
						mapJobDataConfig.Field9 = 1
							and #HireDayDetails.HireDateGreaterThan12Years = 1
					)
					or
					(
						mapJobDataConfig.Field10 = 1
							and #HireDayDetails.HireDateGreaterThan91Days = 1
					)
				)
where DataIOTCSCoverage.mapjobid = @intjobid
and mapDirectionFlag = 0


update DataIOTCSCoverage
set PolicyEligibilityGroupClass = mapJobDataConfig.Field11
from DataIOTCSCoverage
	inner join #HireDayDetails
		on DataIOTCSCoverage.EmployeeID = #HireDayDetails.EmployeeID
	inner join mapJobDataConfig
		on mapJobDataConfig.mapJobID = DataIOTCSCoverage.mapJobID
			and ActiveConfiguration = 1
			and DataIOTCSCoverage.Division = mapJobDataConfig.Field1
			and mapJobDataConfig.Field2 is not null
			and DataIOTCSCoverage.PolicyEligibilityGroupClass = mapJobDataConfig.field2
			and (
					(
						mapJobDataConfig.Field3 = 1
							and #HireDayDetails.HireDateLessThan90Days = 1
					)
					or
					(
						mapJobDataConfig.Field4 = 1
							and #HireDayDetails.HireDateGreaterThan90DaysAndLessThan1Year = 1
					)
					or
					(
						mapJobDataConfig.Field5 = 1
							and #HireDayDetails.HireDateGreaterThan1YearAndLessThan2Years = 1
					)
					or
					(
						mapJobDataConfig.Field6 = 1
							and #HireDayDetails.HireDateGreaterThan2YearsAndLessThan5Years = 1
					)
					or
					(
						mapJobDataConfig.Field7 = 1
							and #HireDayDetails.HireDateGreaterThan5Years = 1
					)
					or
					(
						mapJobDataConfig.Field8 = 1
							and #HireDayDetails.HireDateGreaterThan90DaysAndLessThan12Years = 1
					)
					or
					(
						mapJobDataConfig.Field9 = 1
							and #HireDayDetails.HireDateGreaterThan12Years = 1
					)
					or
					(
						mapJobDataConfig.Field10 = 1
							and #HireDayDetails.HireDateGreaterThan91Days = 1
					)
				)
where DataIOTCSCoverage.mapjobid = @intjobid
and mapDirectionFlag = 0

update f
set EmployeeHomeEmail = g.Field5,
	EmployeeWorkEmail = null
from DataIOTCSFMLA1 f
	left join DataIOGeneric_300 g
		on f.mapjobid = g.mapjobid
			and f.employeeid = g.field2
where f.mapjobid = @intjobid
and f.mapDirectionFlag = 0

update f
set ManagerFirstName = g.Field6,
	ManagerLastName = g.Field7,
	ManagerEmail = g.Field8,
	HoursWorkedInPast12Months = right(replicate('0',6) + isnull(g.Field9,replicate('0',6)),6)
from DataIOTCSFMLA2 f
	left join DataIOGeneric_300 g
		on f.mapjobid = g.mapjobid
			and f.employeeid = g.field2
where f.mapjobid = @intjobid
and f.mapDirectionFlag = 0

Update DataIOTCSTrailer
Set TotalIndividualBasicDataRecords = 
	(Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSDemo Where mapJobId = @intJobID AND mapDirectionFlag = 0 AND mapErrorCode IS NULL),
TotalCoverageRecords = 
	(Select REPLACE(STR(Count (*), 10), ' ', '0') From DataIOTCSCoverage Where mapJobId = @intJobID AND mapDirectionFlag = 0 AND mapErrorCode IS NULL),
TotalPaymentDeductionRecords = replicate('0',9),
TotalFMLA1DataRecords = 
	(Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSFMLA1 Where mapJobId = @intJobID AND mapDirectionFlag = 0 AND mapErrorCode IS NULL),
TotalFMLA2DataRecords = 
	(Select REPLACE(STR(Count (*), 9), ' ', '0') From DataIOTCSFMLA2 Where mapJobId = @intJobID AND mapDirectionFlag = 0 AND mapErrorCode IS NULL)

Where mapJobId = @intJobID 
AND mapDirectionFlag = 0

	/******************************************************************
    New section to update all TCS tables with the EEID from the client file.
	11/22/2021 added TOP(1) to the sub selct for each - client sent 1 duplciate
	*******************************************************************/

	Update DataIOTCSDemo
		Set EmployeeID = (Select TOP(1) Field1 from DataIOGeneric_300
								where mapJobID = @intJobID and Field2 = EmployeeID),
			EmployeeIDType = 'EEID ' 
	Where mapJobID = @intJobID
			and mapDirectionFlag = 0

	Update DataIOTCSCoverage
		Set EmployeeID = (Select TOP(1) Field1 from DataIOGeneric_300
								where mapJobID = @intJobID and Field2 = EmployeeID)
	Where mapJobID = @intJobID
			and mapDirectionFlag = 0

	Update DataIOTCSDeduction
		Set EmployeeID = (Select TOP(1) Field1 from DataIOGeneric_300
								where mapJobID = @intJobID and Field2 = EmployeeID)
	Where mapJobID = @intJobID
			and mapDirectionFlag = 0

	Update DataIOTCSFMLA1
		Set EmployeeID = (Select TOP(1) Field1 from DataIOGeneric_300
								where mapJobID = @intJobID and Field2 = EmployeeID)
	Where mapJobID = @intJobID
			and mapDirectionFlag = 0

	Update DataIOTCSFMLA2
		Set EmployeeID = (Select TOP(1) Field1 from DataIOGeneric_300
								where mapJobID = @intJobID and Field2 = EmployeeID)
	Where mapJobID = @intJobID
			and mapDirectionFlag = 0
	---							End new Code						---

If @@ERROR != 0                        
 Begin                        
  Set @intError = 1                            
  Goto ERRORHANDLER                            
 End                        
                        
Return                        
                        
ErrorHandler:                        
 --Get the SP Name
 Select @varSPName = object_name(@@PROCID)
                        
 -- Store the Error Message in the var                        
 Select @varMessage =                         
  Case @intError                        
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'                        
   Else 'General Error at ' + Cast(@intError as varchar)                        
  End                        
                        
 --This will Raise the Error with the SP Name :: Error Message Set Above                        
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                        
                         
 /*************************************************************************                        
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                        
 *************************************************************************/                        
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                        
                         
                         
 RaisError(@varMessage, 16, 1)                        
                        
 Return                        
                        
End   
 
 go

 dba.stagetodbo