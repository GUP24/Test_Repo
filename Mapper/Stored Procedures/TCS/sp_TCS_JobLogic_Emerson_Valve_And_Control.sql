Create Procedure [Stage].[sp_TCS_JobLogic_Emerson_Valve_And_Control]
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

Authors	:	Seamus Cunningham	18-December-2017
History	:	TASK0323202 - R.Farris  03/06/2019, include revised requirements for product code 8
                                    04/01/2019 - Division, PolicyElgGroup, OfficeName, FMLARecord Creation
									04/12/2019 - Use Division and PEG from Emerson, no defaults
		TASK0377920 - 	Gopala 9/22/2019 updated Office Name and Remote Workers
				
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

Set 	@intClientID		= 20054
SET		@intJobID 			= 5551
SET		@intJobRunLogID		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
*/

Set @varStoredProc = (Select Name From SysObjects Where ID = @@PROCID) 

Begin Try
--/*************************************************************************
--Get Stored Proc Name 
--*************************************************************************/     
--SET @varStoredProc = OBJECT_NAME(@@PROCID)       

/*************************************************************************
Get Job Run Date and Filter for Employment Termination Date
*************************************************************************/           
Declare @dteRunDate as date = getdate()
                                                                                                    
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
	@intJobRunLogID ,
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

/********************************************************************************************
Dynamic Mapping: DataOutTCSDemo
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
	 @intClientID		as mapClientID							-- mapEmployersID
	,@intJobID				as mapJobsID						-- mapJobsID
	,@intJobRunLogID		as mapFileLoadLogID					-- mapFileLoadLogID
	,0
	,@intSystemID
	,'02'					as RecordType						-- RecordType
	,@varCustomerNumber		as CustomerNumber					-- CustomerNumber
	,Right('00000000000' + D.Field4, 11) as EmployeeID   			-- EmployeeID
	,'EEID'					as EmployeeIDType					-- EmployeeIDType
	,Upper(D.Field6)		as EmployeeFirstName				-- EmployeeFirstName
	,Upper(D.Field7)		as EmployeeMiddleName				-- EmployeeMiddleName
	,Upper(D.Field8)		as EmployeeLastName					-- EmployeeLastName
	,D.Field9				as StreetAddress1					-- StreetAddress1							
	,D.Field10				as StreetAddress2					-- StreetAddress2
	,Null					as StreetAddress3					-- StreetAddress3
	,D.Field11				as City								-- City
	,D.Field12				as ResidenceStateProvince			-- ResidenceStateProvince
	
	,D.Field13				 as PostalCode						-- PostalCode

	,D.Field14				as CountryCode						-- CountryCode
	,
	CASE WHEN D.Field41 = 'Y' THEN D.Field12 ELSE D.Field15 END				-- WorkStateProvince
	-- D.Field15				as WorkStateProvince				-- WorkStateProvince
	,Convert(VarChar,Cast(D.Field16 As Date),101) as DateofBirth -- DateofBirth

	,D.Field17				as Gender							-- Gender
	,'UNK'					as MaritalStatus					-- MaritalStatus									
	,D.Field18				as Occupation						-- Occupation
	,Convert(VarChar,Cast(D.Field19 As Date),101) as HireDate	-- HireDate
	,Convert(VarChar,Cast(D.Field21 As Date),101) as EmploymentTerminationDate	-- EmploymentTerminationDate

	,D.Field22				as EmploymentStatus					-- EmploymentStatus
		
	------------------------------------------------------------------------------
	,Right('00000' + replace(cast(cast(D.Field23 as numeric(10,2)) as varchar),'.',''),5) as WeeklyScheduledWorkHours   	-- WeeklyScheduledWorkHours
	,Convert(VarChar,Cast(D.Field30 As Date),101)	as DateofLastSalaryChange	-- DateofLastSalaryChange 
	, 'Y' 					as AccommodatesRestrictions			-- AccommodatesRestrictions									
	, '000000' 				as SickPayHours						-- SickPayHours												
	------------------------------------------------------------------------------
	,Right('000000000' + replace(D.Field3,'-',''), 9) as EmployeeTaxpayerID  -- EmployeeTaxpayerID


	,Convert(VarChar,Cast(D.Field20 As Date),101) as OriginalHireDate	-- OriginalHireDate

from DataInGeneric D 
where MapJobsId = @intJobID

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/********************************************************************************************
Dynamic Mapping: DataIOTCSCoverage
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

SELECT DISTINCT 
	 @intClientID		as mapClientID			-- mapEmployersID
	,@intJobID				as mapJobsID				-- mapJobsID
	,@intJobRunLogID		as mapFileLoadLogID			-- mapFileLoadLogID
	,0
	,@intSystemID
	,'03'					as RecordType				-- RecordType
	,@varCustomerNumber		as CustomerNumber			-- CustomerNumber
	,Right('00000000000' + D.Field4, 11) as EmployeeID   	-- EmployeeID


	,Field32 as PRODUCT 
	,Field33 as POLICY_NBR

	--TASK0323202 R.Farris Begin, '9999' AS Division
--	, case
--	     when Field34 is Null then '9999'
--		 when Field34 = '0000' then '9999'
--	     else Field34
--	  end
      ,field34 AS Division			--TASK0323202 04/12/2019	
	  ,field35 AS Policy_ELG_GRP	--TASK0323202 04/12/2019
--	, '9999' AS POLICY_ELG_GRP
--    , case
--		when Field35 is null then '999'
--		when field35 = '000' then '999'
--		else field35
--	  end
	  --End TASK0323202 R.Farris	

	
	
	, '01' AS Choice

	,Convert(VarChar,Cast(D.Field37 As Date),101) as EFF_DATE_OF_EE_COVG	-- EFF_DATE_OF_EE_COVG
	,Convert(VarChar,Cast(D.Field38 As Date),101) as COVG_TERM_DATE			-- COVG_TERM_DATE
	,Right('00000000' + Replace(D.Field39,'.',''), 8) as EARNINGS   	-- EARNINGS
	, case 
		when Field32 = '0469' then 'WK '
		when Field32 = '0038' then 'MO '
		when field32 = '0008' then 'WK '      --TASK0323202 - R.Farris  03/06/2019
		else Field40
		end as EARNINGS_PRD
--	,  Right('00' + Field36 + '000',6)    --'000000' as EE_POSTTAX_CNTRB_PCT
	,REPLACE(STR(REPLACE(CAST(Field36 AS MONEY)*10,'.',''),6),' ' ,'0')

From DataInGeneric D 
where MapJobsId = @intJobID
AND D.Field32 IS NOT NULL

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/********************************************************************************************
Dynamic Mapping: DataIOTCSFMLA1
********************************************************************************************/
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
)

SELECT DISTINCT 
	 @intClientID		as mapClientID			-- mapEmployersID
	,@intJobID				as mapJobsID				-- mapJobsID
	,@intJobRunLogID		as mapFileLoadLogID			-- mapFileLoadLogID
	,0
	,@intSystemID
	,'05'					as RecordType				-- RecordType
	,@varCustomerNumber		as CustomerNumber			-- CustomerNumber
	,Right('00000000000' + D.Field4, 11) as EmployeeID   	-- EmployeeID
	
	, case 
		when isnull(Field24,'0') = '0' then '9999999999'
		else Field24
		end as EE_HOME_PHONE_NBR

From DataInGeneric D 
where MapJobsId = @intJobID

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/********************************************************************************************
Dynamic Mapping: DataIOTCSFMLA2
********************************************************************************************/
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
)
SELECT DISTINCT 
	 @intClientID		as mapClientID			-- mapEmployersID
	,@intJobID				as mapJobsID				-- mapJobsID
	,@intJobRunLogID		as mapFileLoadLogID			-- mapFileLoadLogID
	,0
	,@intSystemID

	,'06'					as RecordType				-- RecordType
	,@varCustomerNumber		as CustomerNumber			-- CustomerNumber
	,Right('00000000000' + D.Field4, 11) as EmployeeID   	-- EmployeeID
	, Null
	, Null
	, Null
	, D.Field25
	,null
	, D.Field26 
	, D.Field27
	,null
	
	, Right('000000' + replace(cast(cast(D.Field28 as numeric(10,2)) as varchar),'.',''),6) as HR_WRKED_IN_PST_12_MNTHS   	-- HR_WRKED_IN_PST_12_MNTHS
	, D.Field31
	, 'N'
	, 'N'
	, 'N'
	, 'N'
	, 'N'
	, 'N'
	, 'N'
	, 'Y'
	, D.Field18
	--TASK0323202 Beg RFarris
    ,   'Emerson'   --Null --'Emerson Valve and Control'
--	, '099999'
    , D.Field29   
	--TASK0323202 End RFarris
	, Null

From DataInGeneric D 
where MapJobsId = @intJobID

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

--Beg TASK0323202 RFarris
/********************************************************************************************
Update DataIOTCSFMLA2 OFfice name
********************************************************************************************/
/*
SET @varLogMsg = 'Update OfficeName: DataIOTCSFMLA2'  

Update FMLA2
Set FMLA2.OfficeName = JDC.Field2
from dataiotcsfmla2 FMLA2
INNER JOIN mapJobDataConfig JDC    
    on FMLA2.ReportingGroup = JDC.Field1            
    and JDC.ActiveConfiguration = 1    
    AND JDC.mapJobID = FMLA2.mapJobID    
Where FMLA2.mapjobid = @intJobID
and FMLA2.mapDirectionFlag = 0  

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
*/


/********************************************************************************************
Update DataIOTCSFMLA1 removal of Manager Name and Email values
********************************************************************************************/

SET @varLogMsg = 'Update ManagerFirstName/ManagerEmail: DataIOTCSFMLA2'  

Update FMLA2
Set 	FMLA2.ManagerFirstName = NULL, 
	FMLA2.ManagerMiddleName	= NULL,
	FMLA2.ManagerLastName = NULL,
	FMLA2.ManagerEmail = NULL

from dataiotcsfmla2 FMLA2
	INNER JOIN mapJobDataConfig JDC    
	    on FMLA2.ReportingGroup = JDC.Field1  
	    AND JDC.Field3 = 1
	    and JDC.ActiveConfiguration = 1    
	    AND JDC.mapJobID = FMLA2.mapJobID    
Where FMLA2.mapjobid = @intJobID
and FMLA2.mapDirectionFlag = 0  

SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 



/********************************************************************************************
Error out DataIOTCSFMLA2 when reporting group isn't supplied
********************************************************************************************/
SET @varLogMsg = 'Error: DataIOTCSFMLA2'  

	Update FMLA2
	   Set FMLA2.Maperrorcode = '99'
	  from DataIOTCSFMLA2 FMLA2
	where FMLA2.mapjobid = @intJobID
	  and FMLA2.mapDirectionFlag = 0
	  and (FMLA2.ReportingGroup is Null 
        or FMLA2.ReportingGroup = '000000')

 
SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


/********************************************************************************************
Error out DataIOTCSFMLA1 when reporting group isn't supplied
********************************************************************************************/
SET @varLogMsg = 'Error: DataIOTCSFMLA1'  

	Update FMLA1
	Set FMLA1.maperrorcode = '99'
	From dataiotcsfmla1 FMLA1
	Inner join dataiotcsfmla2 fmla2
       On fmla2.mapjobid = fmla1.mapjobid
	  And fmla2.employeeid = fmla1.employeeid
	  And (FMLA2.ReportingGroup is Null 
	  or FMLA2.ReportingGroup = '000000')
	Where fmla1.mapjobid = @intjobid
	  And fmla1.mapdirectionflag = 0
	  

 
SET @varLogMsg = @varLogMsg + ' (RowCount: ' + Cast(@@RowCount as varchar) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  


--End TASK0323202 RFarris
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
