Create Procedure stage.sp_JobLogic_Idexx_Registration                                                                                              
      (                                                                                                
       @intClientID  as int,                                                                                                
       @intJobID  as int,                                                                                                
       @intSystemID  as int,                                                                                                
       @intJobRunLogID  as int,                                                                                                
       @intTestMode  as int,                                                                                                
       @intAuditMode  as int,                                                                                                
       @intTrackChanges as int                                                                                               
      )                                                                                                
                                                                                                
                                                                                                
As                                                                                                
Begin
Begin Try 
/****************************************************************** 
Purpose : This Proc will run job-specific logic for idexx 
 
Inputs : ClientID 
  JobID 
  TestMode 
  AuditMode 
  TrackChanges 
 
Returns : None 
 
Authors : Séamus Cunningham 2019-08-16 
 
History : 
 
Notes : 
 
*******************************************************************/

	Declare @intError    int 
	Declare @varMessage    varchar(255) 
	Declare @varSPName    varchar(50) 
 
	Declare @varStoredProc   varchar(200) 
	Declare @varLogMsg    varchar(500) 

	Declare @vcRegValue    varchar(255) 
	Declare @dteRunDate    DateTime 


/****************************************************************** 
Get Registry Keys
*******************************************************************/ 
SELECT @varStoredProc = OBJECT_NAME(@@PROCID)

/****************************************************************** 
  Set Run Date 
*******************************************************************/ 
	Set @varLogMsg = 'Set Run Date' 
 
	Exec sp_mapGetDBRegValue @intClientID, 
		  @intJobID, 
		  'JobRunDate', 
		  @vcRegValue OUTPUT 
 
	If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
	Begin 
	 Set @dteRunDate = convert(datetime,convert(varchar(8),getdate(),112))
	End 
	Else 
	Begin 
	 Set @dteRunDate = Convert (DateTime, @vcRegValue) 
	End 
 
	SET @vcRegValue = NULL 

	SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112) 
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/****************************************************************** 
Get ArchiveData
*******************************************************************/ 
Set @varLogMsg = 'Get - ArchiveData Data' 

Select Distinct 
	Keyfield1	as CustomerNumber,
	Keyfield2	as ManagerEMPLID, 
	Keyfield3	as ReportGroup,
	Field5		as OriginalEmail,
	Field6		as PreviousEmail

into #ArchiveData
From ArchiveDataIOGeneric_200History
Where mapJobID = @intJobID 
	AND mapErrorCode IS NULL
	AND mapArchiveiscurrent = 1

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Get RollUpFile Data

-	Select all Managers, name and email addresses.  
	To obtain the EEID for the Manager you will need to locate the individual record for this EE. 

-	If the manager has a termination date on the inbound TCS in the EE term date field 
	or the manager no longer exists on the feed then send over a termination. 

*******************************************************************/
Set @varLogMsg = 'Get - Incomming File Data' 

Select  
	
	FMLA2.mapJobID,
	

	FMLA2.CustomerNumber,
	FMLA2.mapDirectionFlag,
	Right('000000000'+Cast(FMLA1.EmployeeID as varchar),9)			as EEID_Manger_EMPLID,
	FMLA2.ManagerFirstName											as User_First_Name,	
	FMLA2.ManagerLastName											as User_Last_Name,
	'00'															as User_CLIENT_NAME_Region,

	rtrim(FMLA2.ManagerEmail)										as Current_User_Email,

	'All Users Absence Manager'										as Job_Descriptions,
	'0001'															as Access_Code,
	Right(FMLA2.ReportingGroup,4)									as Report_Group 
	
	,Demo.EmploymentTerminationDate 

into #DataSelection

From DataIOTCSFMLA2 FMLA2 

	Join DataIOTCSFMLA1 FMLA1
	On FMLA1.mapJobID = FMLA2.mapJobID
	and FMLA1.CustomerNumber = FMLA2.CustomerNumber
	and FMLA1.mapDirectionFlag = FMLA2.mapDirectionFlag
	and FMLA1.EmployeeWorkEmail = FMLA2.ManagerEmail

	Left Join DataIOTCSDemo Demo
	On Demo.mapJobID = FMLA1.mapJobID
	and Demo.CustomerNumber = FMLA1.CustomerNumber
	and Demo.mapDirectionFlag = FMLA1.mapDirectionFlag
	and Demo.EmployeeID = FMLA1.EmployeeID

Where 
FMLA2.mapJobID = @intJobID
and FMLA2.mapDirectionFlag = 1
and Demo.EmploymentTerminationDate is null

Group by 	
	FMLA2.mapJobID,
	FMLA2.CustomerNumber,
	FMLA2.mapDirectionFlag,
	FMLA1.EmployeeID,
	FMLA2.ManagerFirstName,
	FMLA2.ManagerLastName,
	FMLA2.ManagerEmail,
	FMLA2.ReportingGroup
	,Demo.EmploymentTerminationDate

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/****************************************************************** 
Build Output Data
*******************************************************************/
Set @varLogMsg = 'Build Output Data' 

Set @varLogMsg = 'Build Output Data' 

Insert Into DataIOGeneric_200 (                        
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
	 Field10
	)   

Select 
	Data.mapJobID,
	@intJobRunLogID,			-- mapJobRunLogID          
	0,						-- mapDirectionFlag  
	@intSystemID,				-- mapSystemID                      
	@intClientID,				-- mapClientID                                 
	'D',						-- mapRecordType                                   
	Null,						-- mapActionCode                      
	Null,						-- mapErrorCode 

	Data.CustomerNumber,		/* Keyfield1 */
	Data.EEID_Manger_EMPLID,	/* Keyfield2 */
	Data.Report_Group,			/* Keyfield3 */

	Data.EEID_Manger_EMPLID,			/* Field1 */
	
	Data.User_Last_Name,			/* Field2 */	
	Data.User_First_Name,			/* Field3 */	

	Data.User_CLIENT_NAME_Region,		/* Field4 */
	
	
	isnull(AD.PreviousEmail, isnull(AD.OriginalEmail, Data.Current_User_Email)) as Current_User_Email,  /* Field5 */
	Data.Current_User_Email as New_User_Email ,															/* Field6 */

	Data.Job_Descriptions,				/* Field7 */
	Data.Access_Code,					/* Field8 */
	Data.Report_Group,					/* Field9 */
	Null as ActionNeeded				/* Field10 */	

from #DataSelection Data

	Left Join #ArchiveData AD
	On AD.CustomerNumber = Data.CustomerNumber			/* Keyfield1 */
	and AD.ManagerEMPLID = Data.EEID_Manger_EMPLID		/* Keyfield2 */
	and AD.ReportGroup = Data.Report_Group				/* Keyfield3 */


Where 
	Data.mapJobID = @intJobID

Order by Data.EEID_Manger_EMPLID

Select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Drop table #ArchiveData
Drop table #DataSelection

END Try 
/********************************************************************************************** 
**********************************************************************************************/ 

Begin Catch 
 
  --Get the SP Name 
SELECT @varSPName = OBJECT_NAME(@@PROCID)
 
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
 
End Catch 
End

go
dba.stagetodbo
go
