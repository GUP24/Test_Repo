Create Procedure STAGE.sp_TCS_JobLogic_Willis_Towers_Watson_TCS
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
Purpose	:	This Proc will run job-specific logic for Willis Towers Watson TCS 5353

Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
			
Returns	:	None

Authors	:	Seamus Cunningham	11-November-2017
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
SET		@intJobID 			= 5353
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
Get Job Run Date and Filter for Employment Termination Date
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
Get Filter for Employment Termination Date
*************************************************************************/    
Declare @Filtertermdate as varchar(8) =   Convert(VarChar,dateadd(day,-90,@dteRunDate),112) 

SET @varLogMsg = 'Filter by Employment Termination Date: ' + @Filtertermdate    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
          
/*************************************************************************
Get TCS_CustomerNumber From Job Reg
*************************************************************************/              
EXEC sp_mapGetDBRegValue @intClientID,@intJobID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT      

SET @varLogMsg = 'TCS_CustomerNumber: ' + @varCustomerNumber    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/*************************************************************************
Get TCS_CustomerName From Job Reg
*************************************************************************/              
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'TCS_CustomerName',@varTCSCustomerName OUTPUT    
  
SET @varLogMsg = 'TCS_TCSCustomerName: ' + @varTCSCustomerName    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/********************************************************************************************
Get LoadLogId For EMPLOYMENT File
********************************************************************************************/
SET @varLogMsg = 'Get LoadLogId For EMPLOYMENT File'  

Declare @EMPLOYMENTFile_LoadLogId as int 

Declare @EMPLOYMENT_File_Name as varchar(250) 
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'Load_EMPLOYMENT_File_Name',@EMPLOYMENT_File_Name OUTPUT  

Set @EMPLOYMENTFile_LoadLogId = 
(Select Distinct D.mapFileLoadLogId
From DataInGeneric D
Inner Join mapFileLoadLog L
On D.mapJobsId = L.mapJobsId
	And D.mapFileLoadLogId = L.mapFileLoadLogId
	And L.FileName like '%' + @EMPLOYMENT_File_Name + '%'
Where D.mapjobsid = @intJobID 
)

SET @varLogMsg = @varLogMsg + '(' + isnull(@EMPLOYMENT_File_Name,'') + '): ' + isnull(cast(@EMPLOYMENTFile_LoadLogId as varchar),'')
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/********************************************************************************************
Get LoadLogId For PERSONAL File
********************************************************************************************/
SET @varLogMsg = 'Get LoadLogId For PERSONAL File'  

Declare @PERSONALFile_LoadLogId as int 

Declare @PERSONAL_File_Name as varchar(250) 
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'Load_PERSONAL_File_Name',@PERSONAL_File_Name OUTPUT  

Set @PERSONALFile_LoadLogId = 
(Select Distinct D.mapFileLoadLogId
From DataInGeneric D
Inner Join mapFileLoadLog L
On D.mapJobsId = L.mapJobsId
	And D.mapFileLoadLogId = L.mapFileLoadLogId
	And L.FileName like '%' + @PERSONAL_File_Name + '%'
Where D.mapjobsid = @intJobID 
)

SET @varLogMsg = @varLogMsg + '(' + isnull(@PERSONAL_File_Name,'') + '): ' + isnull(cast(@PERSONALFile_LoadLogId as varchar),'')
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/********************************************************************************************
Get LoadLogId For COMP File
********************************************************************************************/
SET @varLogMsg = 'Get LoadLogId For COMP File'  

Declare @COMPFile_LoadLogId as int 

Declare @COMP_File_Name as varchar(250) 
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'Load_COMP_File_Name',@COMP_File_Name OUTPUT  

Set @COMPFile_LoadLogId = 
(Select Distinct D.mapFileLoadLogId
From DataInGeneric D
Inner Join mapFileLoadLog L
On D.mapJobsId = L.mapJobsId
	And D.mapFileLoadLogId = L.mapFileLoadLogId
	And L.FileName like '%' + @COMP_File_Name + '%'
Where D.mapjobsid = @intJobID 
)

SET @varLogMsg = @varLogMsg + '(' + isnull(@COMP_File_Name,'') + '): ' + isnull(cast(@COMPFile_LoadLogId as varchar),'')
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/******************************************************************
Get Config Data - Active FMLA Locations
******************************************************************/
SET @varLogMsg = 'Get Config Data - Active FMLA Locations'  
Declare @DataConfigID as int 

Select 
	@DataConfigID = mapJobDataConfigDetailID 
from mapJobDataConfigDetail
Where MapJobID = @intJobID  

Select Distinct 
	Field1 as LocationNumber,
	Field2 as RolloutPhase,
	Field3 as RolloutDescription
into #ActiveLocations
From mapJobDataConfig
Where MapJobID = @intJobID  
	and mapJobDataConfigDetailID =  @DataConfigID
	and activeconfiguration = 'true'

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/********************************************************************************************
Dynamic Mapping: DataIOTCSHeader
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataIOTCSHeader'  

INSERT INTO DataIOTCSHeader
	(mapDataChangeDate
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,RecordType
	,ProcessDateTime
	,CustomerNumber
	,CustomerName
	,EnrollmentType)

select 
	GetDate() ,
	@intJobID ,
	@intJobRunLogID,
	0,
	@intSystemID ,
	@intClientID ,
	null,
	null ,
	null ,
	'01' ,
	CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000' ,
	@varCustomerNumber,
	@varTCSCustomerName,
	'1'

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/********************************************************************************************
Dynamic Mapping: DataIOTCSDemo
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataOutTCSDemo'  

INSERT INTO DataIOTCSDemo
(
	 mapClientID
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeIDType
	,EmployeeFirstName
	,EmployeeMiddleName
	,EmployeeLastName
	,StreetAddress1
	,StreetAddress2
	,StreetAddress3
	,City
	,ResidenceStateProvince
	,PostalCode
	,CountryCode
	,WorkStateProvince
	,DateofBirth
	,Gender
	,MaritalStatus
	,Occupation
	,HireDate
	,EmploymentTerminationDate
	,EmploymentStatus

	,WeeklyScheduledWorkHours
	,DateofLastSalaryChange
	,AccommodatesRestrictions
	,SickPayHours
	
	,EmployeeTaxpayerID
	,OriginalHireDate
)

SELECT DISTINCT 
	 @intClientID		as mapClientID			-- mapEmployersID
	,@intJobID				as mapJobsID				-- mapJobsID
	,@intJobRunLogID		as mapFileLoadLogID			-- mapFileLoadLogID
	,0
	,@intSystemID
	,'02'					as RecordType				-- RecordType
	,@varCustomerNumber		as CustomerNumber			-- CustomerNumber
	,Right('00000000' + PF.Field3, 8) as EmployeeID   	-- EmployeeID
	,'EEID'					as EmployeeIDType			-- EmployeeIDType
	,Upper(PF.Field4)		as EmployeeFirstName		-- EmployeeFirstName
	,Upper(PF.Field5)		as EmployeeMiddleName		-- EmployeeMiddleName
	,Upper(PF.Field6)		as EmployeeLastName			-- EmployeeLastName
	,PF.Field20				as StreetAddress1			-- StreetAddress1							
	,PF.Field21				as StreetAddress2			-- StreetAddress2
	,PF.Field22				as StreetAddress3			-- StreetAddress3
	,PF.Field23				as City						-- City
	,PF.Field24				as ResidenceStateProvince	-- ResidenceStateProvince
	,Right('00000' + PF.Field25,5) as PostalCode		-- PostalCode
	
	
	,Case 
		When PF.Field24 = 'PR' Then -- ResidenceStateProvince
		isnull(PF.Field26,'PR') 
		When PF.Field24 = 'AE' Then -- ResidenceStateProvince
		isnull(PF.Field26,'FO')
	Else 
		isnull(PF.Field26,'US')
	End as CountryCode									-- CountryCode 

	,PF.Field32				as WorkStateProvince		-- WorkStateProvince
	,Convert(VarChar,Cast(PF.Field12 As Date),101) as DateofBirth -- DateofBirth

	,PF.Field9					as Gender						-- Gender
	,isNull(PF.Field11, 'UNK')	as MaritalStatus				-- MaritalStatus
	,PF.Field56					as Occupation					-- Occupation
	,Convert(VarChar,Cast(PF.Field52 As Date),101) as HireDate	-- HireDate
	,Convert(VarChar,Cast(PF.Field53 As Date),101) as EmploymentTerminationDate	-- EmploymentTerminationDate

	,isnull(EF.Field7,'ACT') as EmploymentStatus				-- EmploymentStatus
		
	------------------------------------------------------------------------------
	, '04000'			as WeeklyScheduledWorkHours	-- WeeklyScheduledWorkHours
	, Null				as DateofLastSalaryChange	-- DateofLastSalaryChange			 
	, 'Y'				as AccommodatesRestrictions	-- AccommodatesRestrictions
	, '000000'			as SickPayHours				-- SickPayHours
	------------------------------------------------------------------------------
	,Right('000000000' + PF.Field2, 9) as EmployeeTaxpayerID  -- EmployeeTaxpayerID


	,Convert(VarChar,Cast(PF.Field50 As Date),101) as OriginalHireDate	-- OriginalHireDate

from DataInGeneric PF /* PERSONAL File */
Join (
	Select D.* 
		from DataInGeneric D 
		Where  
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @EMPLOYMENTFile_LoadLogId
			and D.Field1 = 'D'
		) EF /* EMPLOYMENT File */
	On PF.Field3 = EF.Field2
Where PF.mapjobsid = @intJobID and PF.mapFileLoadLogId = @PERSONALFile_LoadLogId
and Right('00000000' + PF.Field3, 8) Not in (Select EmployeeID From DataInTCSDemo TCSDemo where TCSDemo.mapjobsid = @intJobID ) 
and isnull(PF.Field53, Convert(VarChar, @dteRunDate, 112) ) >= @Filtertermdate
and PF.Field1 = 'D'

/********************************************************************************************
Dynamic Mapping: DataIOTCSDemo
Note: 
********************************************************************************************/
Union
Select DISTINCT
	 @intClientID		as mapClientID			-- mapEmployersID
	,@intJobID				as mapJobsID				-- mapJobsID
	,@intJobRunLogID		as mapFileLoadLogID			-- mapFileLoadLogID
	,0
	,@intSystemID
	,'02'					as RecordType				-- RecordType
	,@varCustomerNumber		as CustomerNumber			-- CustomerNumber
	,TCSDemo.EmployeeID
	,TCSDemo.EmployeeIDType	
	,TCSDemo.EmployeeFirstName	
	,TCSDemo.EmployeeMiddleName	
	,TCSDemo.EmployeeLastName	
	,TCSDemo.StreetAddress1	
	,TCSDemo.StreetAddress2	
	,TCSDemo.StreetAddress3	
	,TCSDemo.City	
	,TCSDemo.ResidenceStateProvince	
	,TCSDemo.PostalCode
	,Case 
		When TCSDemo.ResidenceStateProvince	 = 'PR' THEN -- ResidenceStateProvince
		isnull(TCSDemo.CountryCode,'PR') 
		When TCSDemo.ResidenceStateProvince	 = 'AE' Then -- ResidenceStateProvince
		isnull(TCSDemo.CountryCode,'FO')
	Else 
		isnull(TCSDemo.CountryCode,'US')
	End as CountryCode									-- CountryCode 

	,TCSDemo.WorkStateProvince	
	,Convert(VarChar,Cast(TCSDemo.DateofBirth As Date),101) as DateofBirth
	,TCSDemo.Gender	
	,TCSDemo.MaritalStatus	
	,TCSDemo.Occupation	
	,Convert(VarChar,Cast(TCSDemo.HireDate As Date),101) as HireDate
	,Convert(VarChar,Cast(TCSDemo.EmploymentTerminationDate As Date),101) as EmploymentTerminationDate
	,TCSDemo.EmploymentStatus	
	,TCSDemo.WeeklyScheduledWorkHours	
	,Convert(VarChar,Cast(TCSDemo.DateofLastSalaryChange As Date),101) as DateofLastSalaryChange
	,TCSDemo.AccommodatesRestrictions	
	,TCSDemo.SickPayHours	
	,TCSDemo.EmployeeTaxpayerID	
	,Convert(VarChar,Cast(TCSDemo.OriginalHireDate As Date),101) as OriginalHireDate

From DataInTCSDemo TCSDemo
	where TCSDemo.mapjobsid = @intJobID
	and isnull(Convert(VarChar,Cast(TCSDemo.EmploymentTerminationDate As Date),112), Convert(VarChar, @dteRunDate, 112) ) >= @Filtertermdate

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/********************************************************************************************
Dynamic Mapping: DataIOTCSCoverage
Note: 
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataIOTCSCoverage'  

INSERT INTO DataIOTCSCoverage
(
	 mapClientID
	,mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,RecordType
	,CustomerNumber
	,EmployeeID
	,Product
	,Policy
	,Division
	,PolicyEligibilityGroupClass
	,Choice
	,EffectiveDateofEmployeeCoverage
	,CoverageTerminationDate
	,Earnings
	,EarningsPeriod
	,EmployeePostTaxContribution
)

Select
	@intClientID		as mapClientID			-- mapEmployersID
	,@intJobID			as mapJobsID			-- mapJobsID
	,@intJobRunLogID	as mapFileLoadLogID		-- mapFileLoadLogID
	,0
	,@intSystemID
	
	,TCSCov.RecordType

	,TCSCov.CustomerNumber
	,TCSCov.EmployeeID
	,TCSCov.Product
	,TCSCov.Policy
	,Right('0000' + EF.Field14, 4) as Division
	,TCSCov.PolicyEligibilityGroupClass
	,TCSCov.Choice
	,TCSCov.EffectiveDateofEmployeeCoverage
	,TCSCov.CoverageTerminationDate
	,TCSCov.Earnings
	,TCSCov.EarningsPeriod
	,TCSCov.EmployeePostTaxContribution


from DataInTCSCoverage TCSCov 

    Join (
	Select D.* 
		from DataInGeneric D 
		Where  
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @EMPLOYMENTFile_LoadLogId
			and D.Field1 = 'D'
		) EF /* EMPLOYMENT File */
	On TCSCov.EmployeeID = Right('00000000' + EF.Field2, 8)
	where TCSCov.mapjobsid = @intJobID
	and TCSCov.EmployeeID in (
		Select
		EmployeeID
		From DataInTCSDemo TCSDemo
		where TCSDemo.mapjobsid = @intJobID
		and isnull(Convert(VarChar,Cast(TCSDemo.EmploymentTerminationDate As Date),112), Convert(VarChar, @dteRunDate, 112) ) >= @Filtertermdate
	)

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*****************************************************************************                    
 TCS Mapping - DataIOTCSFMLA1                
******************************************************************************/
SET @varLogMsg = 'Mapping: DataIOTCSFMLA1'  

INSERT INTO DataIOTCSFMLA1
(	
	mapClientID	
	,mapJobID	
	,mapJobRunLogID	
	,mapDirectionFlag
	,mapSystemID

	,RecordType	
	,CustomerNumber	
	,EmployeeID	
	,EmployeeHomePhone	
	,EmployeeWorkPhone	
	,EmployeeWorkPhoneExtension	
	,EmployeeHomeEmail	
	,EmployeeWorkEmail	
	,EmployeeWorkMailStreetAddress1	
	,EmployeeWorkMailStreetAddress2	
	,Filler11
)

SELECT DISTINCT 
	 @intClientID	as mapClientID				-- mapEmployersID
	,@intJobID			as mapJobsID					-- mapJobsID
	,@intJobRunLogID	as mapFileLoadLogID				-- mapFileLoadLogID
	,0
	,@intSystemID

	,'05'				as RecordType					-- RecordType
	,@varCustomerNumber	 as CustomerNumber				-- CustomerNumber
	,Right('00000000' + PF.Field3, 8) as EmployeeID		-- EmployeeID
	,isnull(Replace(PF.Field44,' ', ''),'9999999999')		as EmployeeHomePhone				-- EmployeeHomePhone
	,Replace(PF.Field46,' ', '')							as EmployeeWorkPhone				-- EmployeeWorkPhone
	,Null			as EmployeeWorkPhoneExtension		-- EmployeeWorkPhoneExtension	
	,PF.Field14		as EmployeeHomeEmail				-- EmployeeHomeEmail 	
	,Null			as EmployeeWorkEmail				-- EmployeeWorkEmail			
	,PF.Field28		as EmployeeWorkMailStreetAddress1	-- EmployeeWorkMailStreetAddress1
	,PF.Field29											-- EmployeeWorkMailStreetAddress2
	,Null

from DataInGeneric PF /* PERSONAL File */
Join (
	Select D.* 
		from DataInGeneric D 
		Where  
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @EMPLOYMENTFile_LoadLogId
			and D.Field1 = 'D'
		) EF /* EMPLOYMENT File */
	On PF.Field3 = EF.Field2

	Join #ActiveLocations Active
	On Right('0000' + EF.Field14, 4) = Active.LocationNumber

Where PF.mapjobsid = @intJobID and PF.mapFileLoadLogId = @PERSONALFile_LoadLogId
and isnull(PF.Field53, Convert(VarChar, @dteRunDate, 112) ) >= @Filtertermdate
and PF.Field1 = 'D'

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*****************************************************************************                    
 TCS Mapping - DataIOTCSFMLA2                
******************************************************************************/
SET @varLogMsg = 'Mapping: DataIOTCSFMLA2'  

INSERT INTO DataIOTCSFMLA2
(	
	mapClientID
	,mapJobID	
	,mapJobRunLogID	
	,mapDirectionFlag
	,mapSystemID

	,RecordType	
	,CustomerNumber	
	,EmployeeID	
	,EmployeeWorkMailStreetAddress3	
	,EmployeeWorkCity	
	,EmployeeWorkPostalCode	

	,ManagerFirstName	
	,ManagerMiddleName	
	,ManagerLastName	
	,ManagerEmail	
	,ManagerPhone	
	,HoursWorkedInPast12Months	
	,SalaryorHourlyWageIndicator
		
	,WorkOnSunday	
	,WorkOnMonday	
	,WorkOnTuesday	
	,WorkOnWednesday	
	,WorkOnThursday	
	,WorkOnFriday	
	,WorkOnSaturday	

	,DoDaysOffChangeDuringLeave		
	,EmployeeJobTitle	
	,OfficeName	
	,ReportingGroup	
	,KeyEmployee	
	,Filler26
)

SELECT DISTINCT 
	 @intClientID						as mapClientID				-- mapEmployersID
	,@intJobID							as mapJobID					-- mapJobsID
	,@intJobRunLogID					as mapFileLoadLogID			-- mapFileLoadLogID
	,0
	,@intSystemID

	,'06'								as RecordType				-- RecordType
	,@varCustomerNumber					as CustomerNumber			-- CustomerNumber
	,Right('00000000' + PF.Field3, 8)	as EmployeeID				-- EmployeeID

	,PF.Field30							as EmployeeWorkMailStreetAddress3
	,PF.Field31							as EmployeeWorkCity
	,Right('00000' + PF.Field33, 5)		as EmployeeWorkPostalCode

	,Null								as ManagerFirstName --  'Hours Paid - To be added'
	,Null								as ManagerMiddleName
	,Null								as ManagerLastName
	,Null								as ManagerEmail
	,Null								as ManagerPhone
	,'125000'							as HoursWorkedInPast12Months
	,Case	when CP.Field8 = 'H' then 'H'							
			when CP.Field8 = 'A' then 'S'
			Else Null End					as SalaryorHourlyWageIndicator

	,'N'								as WorkOnSunday
	,'N'								as WorkOnMonday
	,'N'								as WorkOnTuesday
	,'N'								as WorkOnWednesday
	,'N'								as WorkOnThursday
	,'N'								as WorkOnFriday
	,'N'								as WorkOnSaturday
	
	,'Y'
	,PF.Field56							as EmployeeJobTitle
	,'Costco'
	,Right('000000' + EF.Field14, 6)
	,'N'
	,null

	from DataInGeneric PF /* PERSONAL File */
	
	Join (
	Select D.* 
		from DataInGeneric D 
		Where  
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @EMPLOYMENTFile_LoadLogId
			and D.Field1 = 'D'
		) EF /* EMPLOYMENT File */
	On PF.Field3 = EF.Field2

	Join #ActiveLocations Active
	On Right('0000' + EF.Field14, 4) = Active.LocationNumber

	Left Join (
	Select D.* 
		from DataInGeneric D 
		Where 
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @COMPFile_LoadLogId
			and D.Field1 = 'D'
		) CP /* COMP File */
	On PF.Field3 = CP.Field2 -- EmployeeID

Where PF.mapjobsid = @intJobID and PF.mapFileLoadLogId = @PERSONALFile_LoadLogId
and isnull(PF.Field53, Convert(VarChar, @dteRunDate, 112) ) >= @Filtertermdate
and PF.Field1 = 'D'

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/*****************************************************************************                    
 Record-08 Mapping - DataIOTCSRecord8                
******************************************************************************/  

	Set @varLogMsg = 'Mapping: Record8 Data - DataIOTCSRecord8'

	Delete From DataIOTCSRecord8
	Where mapJobID = @intJobId

	Insert Into DataIOTCSRecord8 (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		CustomerNumber,
		EmployeeID,
		mapRecordType,
		Field1,
		Field2,
		Field3,
		Field4,
		Field5)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID ,
		1,
		1,
		@intClientID,
		@varCustomerNumber,
		Right('00000000' + PF.Field3, 8)				as EmployeeID,

		'08',
		Null,
		PF.Field2										as SSN, 
		Null,
		EF.Field32										as LocationName,
		Right('0000' + EF.Field14, 4)					as LocationNumber
		
	from DataInGeneric PF /* PERSONAL File */
	Join (
	Select D.* 
		from DataInGeneric D 
		Where  
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @EMPLOYMENTFile_LoadLogId
			and D.Field1 = 'D'
		) EF /* EMPLOYMENT File */
	On PF.Field3 = EF.Field2

	Left Join (
	Select D.* 
		from DataInGeneric D 
		Where 
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @COMPFile_LoadLogId
			and D.Field1 = 'D'
		) CP /* COMP File */
	On PF.Field3 = CP.Field2 -- EmployeeID

	Where PF.mapjobsid = @intJobID and PF.mapFileLoadLogId = @PERSONALFile_LoadLogId
	/********* Do not Filter Termed records for Record-08  ********* 
	and isnull(PF.Field53, Convert(VarChar, @dteRunDate, 112) ) >= @Filtertermdate 
	****************************************************************/
	and PF.Field1 = 'D'


	Set @varLogMsg = @varLogMsg + ' - ' + CAST (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*****************************************************************************                    
 TCS Mapping - DataIOTCSTrailer                
******************************************************************************/
SET @varLogMsg = 'Mapping: DataIOTCSTrailer'  

Insert Into DataIOTCSTrailer (
        mapDataChangeDate,
        mapJobID,
        mapJobRunLogID,
        mapDirectionFlag,
        mapSystemID,
        mapClientID,
        RecordType,
        CustomerNumber               )
Values (
        GetDate (),
        @intJobID,
        @intJobRunLogID,
        0,
        @intSystemID,
        @intClientID,
        '99',
        @varCustomerNumber
        )         

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID    

/*****************************************************************************                    
 Record-08 Mapping - DataIOGenericWTW                
******************************************************************************/  
SET @varLogMsg = 'Mapping: Record-08 DataIOGenericWTW'  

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
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,

	Field21,
	Field22
)
Select Distinct
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'08',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode

	@varCustomerNumber,								-- KeyField1
	Right('00000000' + PF.Field3, 8),				-- KeyField2
	Right('00000000' + PF.Field3, 8),				-- KeyField3

	'08'											as RecordType,
	@varCustomerNumber								as CustomerNumber,
	PF.Field2										as SSN, 
	Right('00000000' + PF.Field3, 8)				as EmployeeID,

	EF.Field32 as LocationName,						--	Location Name			
		
	Right('0000' + EF.Field14, 4)		
	as 	LocationNumber,								--	Location Number
	
	EF.Field15 as Department,						--  Department				
	EF.Field16 as RegionCode,						--  Region Code				
	EF.Field13 as DistrictCode,						--  District Code			

	Case 
		When PF.Field53 is null Then 'Active' 
		Else 'Terminated' End 
		As EmployeeStatus,							--  Employee Status
	

	Convert(VarChar,Cast(PF.Field53 As Date),101) 
	as EmploymentTerminationDate,					--  EE Employment Termination Date

	Convert(VarChar,Cast(PF.Field51 As Date),101) 				
	as AdjustedHireDate,							--  Adjusted hire Date

	Convert(VarChar,Cast(PF.Field50 As Date),101) 				
	as OriginalHireDate,							--  Original Hire Date
	
	Convert(VarChar,Cast(PF.Field52 As Date),101) 				
	as  MostRecentHireDate,							--   Most Recent Hire Date


	Case	when CP.Field8 = 'H' then 'Hourly'							
			when CP.Field8 = 'A' then 'Salary'
			Else Null End
			as SalaryorHourlyWageIndicator,			--  Hourly or Salary Indicator 

	PF.Field56 as JobTitle,							--  Job Title
	PF.Field57 as JobCode,							--  Job Code
	PF.Field32 as WorkState,						--  Work State

	EF.Field9  as EmploymentClass, 					--  Employment Class

	Case
		when EF.Field8 = '1' AND EF.Field9 = 'A1' Then 'PT Hrly W OT EA'
		when EF.Field8 = '1' AND EF.Field9 = 'A2' Then 'FT Hrly W OT EA'
		when EF.Field8 = '1' AND EF.Field9 = 'A4' Then 'PT Hrly W OT ECU'
		when EF.Field8 = '1' AND EF.Field9 = 'A5' Then 'FT Hrly W OT ECU'
		when EF.Field8 = '1' AND EF.Field9 = 'A7' Then 'PT Hrly W OT WCU'
		when EF.Field8 = '1' AND EF.Field9 = 'A8' Then 'FT Hrly W OT WCU'
		when EF.Field8 = '1' AND EF.Field9 = 'B1' Then 'FT Salary W OT EA'
		when EF.Field8 = '1' AND EF.Field9 = 'B2' Then 'FT Salary No OT EA'
		when EF.Field8 = '2' AND EF.Field9 = 'A1' Then 'PT Hrly W OT EA'
		when EF.Field8 = '2' AND EF.Field9 = 'A4' Then 'PT Hrly W OT ECU'
		when EF.Field8 = '2' AND EF.Field9 = 'A7' Then 'PT Hrly W OT WCU'
		when EF.Field8 = '2' AND EF.Field9 = 'B4' Then 'LPT Hrly W OT EA'
		when EF.Field8 = '2' AND EF.Field9 = 'B6' Then 'LPT Hrly W OT ECU'
		when EF.Field8 = '2' AND EF.Field9 = 'B7' Then 'LPT Hrly W OT WCU'
		when EF.Field8 = '3' AND EF.Field9 = 'B4' Then 'LPT Hrly W OT EA'
		when EF.Field8 = '3' AND EF.Field9 = 'B6' Then 'LPT Hrly W OT ECU'
		when EF.Field8 = '3' AND EF.Field9 = 'B7' Then 'LPT Hrly W OT WCU'
		when EF.Field8 = '4' AND EF.Field9 = 'A1' Then 'PT Hrly W OT EA'
		when EF.Field8 = '4' AND EF.Field9 = 'B2' Then 'FT Hrly W OT EA'
		when EF.Field8 = '4' AND EF.Field9 = 'B4' Then 'LPT Hrly W OT EA'
		when EF.Field8 = '5' AND EF.Field9 = 'B2' Then 'FT Salary No OT EA'
		when EF.Field8 = '5' AND EF.Field9 = 'X3' Then 'Benefits Only'
		when EF.Field8 = '5' AND EF.Field9 = 'X4' Then 'Advisor'
		when EF.Field8 = '6' AND EF.Field9 = 'B2' Then 'FT Salary No OT EA'
		when EF.Field8 = '7' AND EF.Field9 = 'B2' Then 'FT Salary No OT EA'
		when EF.Field8 = '8' AND EF.Field9 = 'C1' Then 'Contractor'
		when EF.Field8 = '8' AND EF.Field9 = 'X0' Then 'Ex-Spouse'
		when EF.Field8 = '8' AND EF.Field9 = 'X1' Then 'NW Atlantic Partners'
		when EF.Field8 = '8' AND EF.Field9 = 'X2' Then 'Ongoing Relationship'
		when EF.Field8 = '8' AND EF.Field9 = 'X5' Then 'Citizen Wrkg Abroad'
		when EF.Field8 = '9' AND EF.Field9 = 'B2' Then 'FT Salary No OT EA'
	Else Null End as EmploymentClassDescription,

	Case
		when EF.Field8 = '1' AND EF.Field9 = 'A1' Then 'PART-TIME'
		when EF.Field8 = '1' AND EF.Field9 = 'A2' Then 'FULL-TIME'
		when EF.Field8 = '1' AND EF.Field9 = 'A4' Then 'PART-TIME'
		when EF.Field8 = '1' AND EF.Field9 = 'A5' Then 'FULL-TIME'
		when EF.Field8 = '1' AND EF.Field9 = 'A7' Then 'PART-TIME'
		when EF.Field8 = '1' AND EF.Field9 = 'A8' Then 'FULL-TIME'
		when EF.Field8 = '1' AND EF.Field9 = 'B1' Then 'FULL-TIME'
		when EF.Field8 = '1' AND EF.Field9 = 'B2' Then 'FULL-TIME'
		when EF.Field8 = '2' AND EF.Field9 = 'A1' Then 'PART-TIME'
		when EF.Field8 = '2' AND EF.Field9 = 'A4' Then 'PART-TIME'
		when EF.Field8 = '2' AND EF.Field9 = 'A7' Then 'PART-TIME'
		when EF.Field8 = '2' AND EF.Field9 = 'B4' Then 'LIMITED PART-TIME'
		when EF.Field8 = '2' AND EF.Field9 = 'B6' Then 'LIMITED PART-TIME'
		when EF.Field8 = '2' AND EF.Field9 = 'B7' Then 'LIMITED PART-TIME'
		when EF.Field8 = '3' AND EF.Field9 = 'B4' Then 'LIMITED PART-TIME'
		when EF.Field8 = '3' AND EF.Field9 = 'B6' Then 'LIMITED PART-TIME'
		when EF.Field8 = '3' AND EF.Field9 = 'B7' Then 'LIMITED PART-TIME'
		when EF.Field8 = '4' AND EF.Field9 = 'A1' Then 'PART-TIME'
		when EF.Field8 = '4' AND EF.Field9 = 'B2' Then 'FULL-TIME'
		when EF.Field8 = '4' AND EF.Field9 = 'B4' Then 'LIMITED PART-TIME'
		when EF.Field8 = '5' AND EF.Field9 = 'B2' Then 'FULL-TIME'
		when EF.Field8 = '5' AND EF.Field9 = 'X3' Then 'Benefits Only'
		when EF.Field8 = '5' AND EF.Field9 = 'X4' Then 'Advisor'
		when EF.Field8 = '6' AND EF.Field9 = 'B2' Then 'FULL-TIME'
		when EF.Field8 = '7' AND EF.Field9 = 'B2' Then 'FULL-TIME'
		when EF.Field8 = '8' AND EF.Field9 = 'C1' Then 'Contractor'
		when EF.Field8 = '8' AND EF.Field9 = 'X0' Then 'Ex-Spouse'
		when EF.Field8 = '8' AND EF.Field9 = 'X1' Then 'NW Atlantic Partners'
		when EF.Field8 = '8' AND EF.Field9 = 'X2' Then 'Ongoing Relationship'
		when EF.Field8 = '8' AND EF.Field9 = 'X5' Then 'Citizen Wrkg Abroad'
		when EF.Field8 = '9' AND EF.Field9 = 'B2' Then 'FULL-TIME'
	Else Null End as 'FTEDescription'

	,EF.Field8 AS 'SubStatusCode' 

from DataInGeneric PF /* PERSONAL File */
Join (
	Select D.* 
		from DataInGeneric D 
		Where  
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @EMPLOYMENTFile_LoadLogId
			and D.Field1 = 'D'
		) EF /* EMPLOYMENT File */
	On PF.Field3 = EF.Field2

	Left Join (
	Select D.* 
		from DataInGeneric D 
		Where 
			D.mapjobsid = @intJobID 
			and D.mapFileLoadLogId = @COMPFile_LoadLogId
			and D.Field1 = 'D'
		) CP /* COMP File */
	On PF.Field3 = CP.Field2 -- EmployeeID

Where PF.mapjobsid = @intJobID and PF.mapFileLoadLogId = @PERSONALFile_LoadLogId
/********* Do not Filter Termed records for Record-08  ********* 
and isnull(PF.Field53, Convert(VarChar, @dteRunDate, 112) ) >= @Filtertermdate 
****************************************************************/
and PF.Field1 = 'D'

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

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