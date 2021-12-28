CREATE PROCEDURE stage.sp_TCS_JobLogic_DeutscheBank_T01 
 (            
  @intEmployersID   as int,             
  @intJobsID      as int,            
  @intLogLoadID    as int,            
  @intTestMode    as int,            
  @intAuditMode    as int,            
  @intTrackChanges as int            
 )            
          
AS          
          
/******************************************************************          
Purpose : This Proc will run job-specific logic for the TCS file processor          
          
Inputs  :   EmployersID          
   JobID          
   LoadLogID          
   TestMode          
   AuditMode          
   TrackChanges          
            
Returns :   None          
          
Authors : Sean Macklin   QC#101151  09/28/2010          
          
History:           
          
Notes:            
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
DECLARE @intTestMode  int          
DECLARE @intAuditMode  int          
DECLARE @intTrackChanges int          
          
SET  @intEmployersID  = 20017          
SET  @intJobsID    = 1426      
SET  @intLogLoadID   = -1          
SET  @intTestMode   = 1          
SET  @intAuditMode  = 0          
SET  @intTrackChanges = 0          
          
          
EXEC  [dbo].[sp_TCS_JobLogic_DeutscheBank_T011]    @intEmployersID,           
              @intJobsID,          
              @intLogLoadID,          
              @intTestMode,          
              @intAuditMode,          
              @intTrackChanges          
*******************************************************************/          
          
DECLARE @intError    int          
DECLARE @varMessage    varchar(255)          
DECLARE @varSPName    varchar(50)          
DECLARE @varStoredProc   varchar(200)          
DECLARE @varLogMsg    varchar(200)          
          
/*          
 DECLARE @intEmployersID  int          
 DECLARE @intJobsID   int          
 DECLARE @intLogLoadID  int          
 DECLARE @intTestMode  int          
 DECLARE @intAuditMode  int          
 DECLARE @intTrackChanges int          
          
 SET  @intEmployersID  = 20002          
 SET  @intJobsID    = 1401          
 SET  @intLogLoadID   = -1          
 SET  @intTestMode   = 1          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 0          
*/          
          
          
          
SET NOCOUNT ON          
          
SET @varStoredProc = 'sp_TCS_JobLogic_DeutscheBank_T01'          
   
/*****************************************************************************          
 Update Reporting Group         
******************************************************************************/           

Set @varLogMsg = 'Update Reporting Group'          
          
Update DOFMLA2
Set 
	DOFMLA2.ReportingGroup = Case
		When RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And RTrim (IsNull (DIDemo.ResidenceStateProvince,'')) = '' Then '999999'
		When DIDemo.WorkStateProvince = 'AL' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'AL') Then '000001'
		When DIDemo.WorkStateProvince = 'AK' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'AK') Then '000002'
		When DIDemo.WorkStateProvince = 'AZ' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'AZ') Then '000003'
		When DIDemo.WorkStateProvince = 'AR' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'AR') Then '000004'
		When DIDemo.WorkStateProvince = 'CA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'CA') Then '000005'
		When DIDemo.WorkStateProvince = 'CO' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'CO') Then '000006'
		When DIDemo.WorkStateProvince = 'CT' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'CT') Then '000007'
		When DIDemo.WorkStateProvince = 'DE' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'DE') Then '000008'
		When DIDemo.WorkStateProvince = 'FL' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'FL') Then '000009'
		When DIDemo.WorkStateProvince = 'GA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'GA') Then '000010'
		When DIDemo.WorkStateProvince = 'HI' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'HI') Then '000011'
		When DIDemo.WorkStateProvince = 'ID' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'ID') Then '000012'
		When DIDemo.WorkStateProvince = 'IL' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'IL') Then '000013'
		When DIDemo.WorkStateProvince = 'IN' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'IN') Then '000014'
		When DIDemo.WorkStateProvince = 'IA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'IA') Then '000015'
		When DIDemo.WorkStateProvince = 'KD' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'KD') Then '000016'
		When DIDemo.WorkStateProvince = 'KY' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'KY') Then '000017'
		When DIDemo.WorkStateProvince = 'LA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'LA') Then '000018'
		When DIDemo.WorkStateProvince = 'ME' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'ME') Then '000019'
		When DIDemo.WorkStateProvince = 'MD' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'MD') Then '000020'
		When DIDemo.WorkStateProvince = 'MA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'MA') Then '000021'
		When DIDemo.WorkStateProvince = 'MI' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'MI') Then '000022'
		When DIDemo.WorkStateProvince = 'MN' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'MN') Then '000023'
		When DIDemo.WorkStateProvince = 'MS' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'MS') Then '000024'
		When DIDemo.WorkStateProvince = 'MO' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'MO') Then '000025'
		When DIDemo.WorkStateProvince = 'MT' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'MT') Then '000026'
		When DIDemo.WorkStateProvince = 'NE' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'NE') Then '000027'
		When DIDemo.WorkStateProvince = 'NV' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'NV') Then '000028'
		When DIDemo.WorkStateProvince = 'NH' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'NH') Then '000029'
		When DIDemo.WorkStateProvince = 'NJ' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'NJ') Then '000030'
		When DIDemo.WorkStateProvince = 'NM' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'NM') Then '000031'
		When DIDemo.WorkStateProvince = 'NY' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'NY') Then '000032'
		When DIDemo.WorkStateProvince = 'NC' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'NV') Then '000033'
		When DIDemo.WorkStateProvince = 'ND' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'ND') Then '000034'
		When DIDemo.WorkStateProvince = 'OH' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'OH') Then '000035'
		When DIDemo.WorkStateProvince = 'OK' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'OK') Then '000036'
		When DIDemo.WorkStateProvince = 'OR' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'OR') Then '000037'
		When DIDemo.WorkStateProvince = 'PA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'PA') Then '000038'
		When DIDemo.WorkStateProvince = 'RI' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'RI') Then '000039'
		When DIDemo.WorkStateProvince = 'SC' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'SC') Then '000040'
		When DIDemo.WorkStateProvince = 'SD' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'SD') Then '000041'
		When DIDemo.WorkStateProvince = 'TN' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'TN') Then '000042'
		When DIDemo.WorkStateProvince = 'TX' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'TX') Then '000043'
		When DIDemo.WorkStateProvince = 'UT' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'UT') Then '000044'
		When DIDemo.WorkStateProvince = 'VT' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'VT') Then '000045'
		When DIDemo.WorkStateProvince = 'VA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'VA') Then '000046'
		When DIDemo.WorkStateProvince = 'WA' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'WA') Then '000047'
		When DIDemo.WorkStateProvince = 'WV' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'WV') Then '000048'
		When DIDemo.WorkStateProvince = 'WI' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'WT') Then '000049'
		When DIDemo.WorkStateProvince = 'WY' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'WY') Then '000050'
		When DIDemo.WorkStateProvince = 'DC' or (RTrim (IsNull (DIDemo.WorkStateProvince,'')) = '' And DIDemo.ResidenceStateProvince = 'DC') Then '000051'
		Else '999999' End
From DataOutTCSFMLA2 DOFMLA2
Inner Join DataInTCSDemo DIDemo On
		DIDemo.mapJobsID = DOFMLA2.mapJobsID 
	and DIDemo.EmployeeID = DOFMLA2.EmployeeID 
Where DOFMLA2.mapEmployersID = @intEmployersID
	and DOFMLA2.mapJobsID = @intJobsID
	
Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR          
          
/*****************************************************************************          
 Create  Coverage Records Product 0469   
******************************************************************************/           

Set @varLogMsg = 'Create Coverage Records Product 0469'          
          
Insert Into DataOutTCSCoverage (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	RecordType,
	CustomerNumber,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution,
	Filler14,
	ProductBAFFCode,
	OptionBAFFCode,
	CoverageLevelBAFFCode,
	AdditionalInformation,
	CampusProductsID,
	CampusOptionsID,
	CampuseeCoverageLevelsID,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag)
Select Distinct 
	DICovg.mapEmployersID,
	DICovg.mapJobsID,
	DICovg.mapFileLoadLogID,
	DICovg.PersonsID,
	DICovg.SubscriberMapperID,
	DICovg.IsSubscriber,
	DICovg.PersonsMapperID,
	DICovg.DependentsMapperID,
	DICovg.MapperID,
	DICovg.RecordType,
	DICovg.CustomerNumber,
	DICovg.EmployeeID,
	'0469',										--Product
	'00586222',									--Policy
	Case DICovg.Division
		When '0000' Then '0001'
		When '0002' Then '0003'
		Else DICovg.Division
	End,										--Division
	'001',										--PolicyEligibilityGroupClass,
	'01',										--Choice,
	Case
		When Rtrim (IsNull (DIDemo.HireDate,'')) = '' or Right (DIDemo.HireDate,4) <'2003' Then '01/01/2003'
		Else DIDemo.HireDate
	End,										--EffectiveDateofEmployeeCoverage,
	DIDemo.EmploymentTerminationDate,			--CoverageTerminationDate,
	Replicate ('0',8-Len (RTrim (Cast (Round (Cast (DICovg.Earnings as decimal) /52,0)As Int)))) + RTrim (Cast (Round (Cast (DICovg.Earnings as decimal) /52,0)As Int)),	--DICovg.Earnings,
	EarningsPeriod = 'WK',						--EarningsPeriod,
	'000000',									--EmployeePostTaxContribution
	DICovg.Filler14,
	DICovg.ProductBAFFCode,
	DICovg.OptionBAFFCode,
	DICovg.CoverageLevelBAFFCode,
	DICovg.AdditionalInformation,
	DICovg.CampusProductsID,
	DICovg.CampusOptionsID,
	DICovg.CampuseeCoverageLevelsID,
	DICovg.ProcessOrder,
	DICovg.IncludeInFile,
	DICovg.ArchiveData,
	DICovg.ErrorFlag,
	DICovg.ActionFlag
From DataInTCSCoverage DICovg
Inner Join DataInTCSDemo DIDemo On
		DIDemo.mapJobsID = DICovg.mapJobsID 
	and DIDemo.EmployeeID = DICovg.EmployeeID 
Where
		DICovg.mapEmployersID = @intEmployersID
	and DICovg.mapJobsID = @intJobsID
	and DIDemo.EmploymentStatus In ('ACT','LTD','LOA')

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR          
          
/*****************************************************************************          
 Create Coverage Records Product 0475
******************************************************************************/           

Set @varLogMsg = 'Create Coverage Records Product 0475'          
          
Insert Into DataOutTCSCoverage (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	RecordType,
	CustomerNumber,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution,
	Filler14,
	ProductBAFFCode,
	OptionBAFFCode,
	CoverageLevelBAFFCode,
	AdditionalInformation,
	CampusProductsID,
	CampusOptionsID,
	CampuseeCoverageLevelsID,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag)
Select Distinct 
	DICovg.mapEmployersID,
	DICovg.mapJobsID,
	DICovg.mapFileLoadLogID,
	DICovg.PersonsID,
	DICovg.SubscriberMapperID,
	DICovg.IsSubscriber,
	DICovg.PersonsMapperID,
	DICovg.DependentsMapperID,
	DICovg.MapperID,
	DICovg.RecordType,
	DICovg.CustomerNumber,
	DICovg.EmployeeID,
	'0475',										--Product
	'00586425',									--Policy
	Case DICovg.Division
		When '0000' Then '0001'
		When '0002' Then '0003'
		Else DICovg.Division
	End,										--Division
	'001',										--PolicyEligibilityGroupClass,
	'01',										--Choice,
	Case
		When Rtrim (IsNull (DIDemo.HireDate,'')) = '' or Right (DIDemo.HireDate,4) <'2003' Then '01/01/2003'
		Else DIDemo.HireDate
	End,										--EffectiveDateofEmployeeCoverage,
	DIDemo.EmploymentTerminationDate,			--CoverageTerminationDate,
	'00000000',									--DICovg.Earnings,
	EarningsPeriod = 'WK',						--EarningsPeriod,
	'000000',									--EmployeePostTaxContribution
	DICovg.Filler14,
	DICovg.ProductBAFFCode,
	DICovg.OptionBAFFCode,
	DICovg.CoverageLevelBAFFCode,
	DICovg.AdditionalInformation,
	DICovg.CampusProductsID,
	DICovg.CampusOptionsID,
	DICovg.CampuseeCoverageLevelsID,
	DICovg.ProcessOrder,
	DICovg.IncludeInFile,
	DICovg.ArchiveData,
	DICovg.ErrorFlag,
	DICovg.ActionFlag
From DataInTCSCoverage DICovg
Inner Join DataInTCSDemo DIDemo On
		DIDemo.mapJobsID = DICovg.mapJobsID 
	and DIDemo.EmployeeID = DICovg.EmployeeID 
Where
		DICovg.mapEmployersID = @intEmployersID
	and DICovg.mapJobsID = @intJobsID
	and DIDemo.EmploymentStatus In ('ACT','LTD')
	and DIDemo.WorkStateProvince = 'NJ'

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR          
          
/*****************************************************************************          
Create  Coverage Records Product 0470      
******************************************************************************/           

Set @varLogMsg = 'Create Coverage Records Product 0470'          
          
Insert Into DataOutTCSCoverage (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	RecordType,
	CustomerNumber,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution,
	Filler14,
	ProductBAFFCode,
	OptionBAFFCode,
	CoverageLevelBAFFCode,
	AdditionalInformation,
	CampusProductsID,
	CampusOptionsID,
	CampuseeCoverageLevelsID,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag)
Select Distinct 
	DICovg.mapEmployersID,
	DICovg.mapJobsID,
	DICovg.mapFileLoadLogID,
	DICovg.PersonsID,
	DICovg.SubscriberMapperID,
	DICovg.IsSubscriber,
	DICovg.PersonsMapperID,
	DICovg.DependentsMapperID,
	DICovg.MapperID,
	DICovg.RecordType,
	DICovg.CustomerNumber,
	DICovg.EmployeeID,
	'0470',										--Product
	'00586426',									--Policy
	Case DICovg.Division
		When '0000' Then '0001'
		When '0002' Then '0003'
		Else DICovg.Division
	End,										--Division
	'001',										--PolicyEligibilityGroupClass,
	'01',										--Choice,
	Case
		When Rtrim (IsNull (DIDemo.HireDate,'')) = '' or Right (DIDemo.HireDate,4) <'2003' Then '01/01/2003'
		Else DIDemo.HireDate
	End,										--EffectiveDateofEmployeeCoverage,
	DIDemo.EmploymentTerminationDate,			--CoverageTerminationDate,
	'00000000',									--DICovg.Earnings,
	EarningsPeriod = 'WK',						--EarningsPeriod,
	'000000',									--EmployeePostTaxContribution
	DICovg.Filler14,
	DICovg.ProductBAFFCode,
	DICovg.OptionBAFFCode,
	DICovg.CoverageLevelBAFFCode,
	DICovg.AdditionalInformation,
	DICovg.CampusProductsID,
	DICovg.CampusOptionsID,
	DICovg.CampuseeCoverageLevelsID,
	DICovg.ProcessOrder,
	DICovg.IncludeInFile,
	DICovg.ArchiveData,
	DICovg.ErrorFlag,
	DICovg.ActionFlag
From DataInTCSCoverage DICovg
Inner Join DataInTCSDemo DIDemo On
		DIDemo.mapJobsID = DICovg.mapJobsID 
	and DIDemo.EmployeeID = DICovg.EmployeeID 
Where
		DICovg.mapEmployersID = @intEmployersID
	and DICovg.mapJobsID = @intJobsID
	and DIDemo.EmploymentStatus In ('ACT','LTD')
	and DIDemo.WorkStateProvince = 'NY'

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR          

/*****************************************************************************          
 Update Trailer Record Counts
******************************************************************************/      
   
Set @varLogMsg = 'Update Trailer Record Counts'   
Exec sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID 
Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

Return

ERRORHANDLER:          
 --Get the SP Name          
SELECT @varSPName = OBJECT_NAME(@@PROCID)


          
 -- Store the Error Message in the var          
 SELECT @varMessage =           
  CASE @intError          
   WHEN 10 THEN 'Error at ' + @varLogMsg          
   ELSE 'General Error at #' + Cast(@intError as varchar)          
  END          
          
 --This will Raise the Error with the SP Name :: Error Message Set Above          
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')          
           
 /*************************************************************************          
  Log Error and Conclude Job Logging to mapDataProcessorMonitor          
 *************************************************************************/          
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0          
           
           
 RAISERROR(@varMessage, 16, 1)          
          
 RETURN

go
dba.stagetodbo
go
