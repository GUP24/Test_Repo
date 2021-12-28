CREATE PROCEDURE [STAGE].[sp_JobLogic_Generic_STD_LTD_Load_CVS_Caremark]	
	(
			@intEmployersID  as int,   
        	@intJobsID    as int,  
        	@intLogLoadID  as int,  
        	@intTestMode  as int,  
        	@intAuditMode  as int,  
        	@intTrackChanges  as int  
	)

AS

/******************************************************************
Purpose :	This Proc will perform the Inbound Interface
			logic for Generic formatted IBM Demo files to Campus for CVS/Caremark
			for the STD / LTD load into a Mapper table for manual data correction

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins		07/17/2009

History:	
								
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 131
	SET 	@intJobsID 			= 1319
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec sp_JobLogic_Generic_STD_LTD_Load_CVS_Caremark	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
													@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)
DECLARE	@DefaultClassDateToHireDateWhenGreater		varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= 131
	SET 	@intJobsID 			= 1319
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/
SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Generic_STD_LTD_Load_CVS_Caremark'


/*************************************************************************
	Load the DC Table in Mapper for Life records
*************************************************************************/

DELETE FROM CVS_Life_DC

INSERT INTO CVS_Life_DC
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordID,
	RecordType,
	LastName,
	FirstName,
	MidInitial,
	SSN,
	Emplid,
	Address1,
	Address2,
	City,
	State,
	Zip,
	Location,
	Emp_DOB,
	Full_Part,
	FLSA,
	EmployeeSmoker,
	Ann_Earn,
	Sup_Vol,
	Sup_Cov_Eff_Dt,
	Sup_Cov_End_Dt,
	Sup_Sal_Mult,
	Sup_Prem,
	Sup_Sp_Vol,
	Sup_Sp_Cov_Eff_Dt,
	Sup_Sp_Cov_End_Dt,
	Sup_Sp_Prem,
	Sup_Sp_Smoker,
	Sup_Sp_DOB,
	Sup_Ch_Vol,
	Sup_Ch_Cov_Eff_Dt,
	Sup_Ch_Cov_End_Dt,
	Sup_Ch_Prem,
	Add_Vol,
	ADD_Cov_Eff_Dt,
	ADD_Cov_End_Dt,
	ADD_Sal_Mult,
	ADD_Prem,
	Pay_Freq,
	Bas_Vol,
	Bas_Cov_Eff_Dt,
	Bas_Cov_End_Dt,
	Bas_ADD_Vol,
	Bas_ADD_Cov_Eff_Dt,
	Bas_ADD_Cov_End_Dt,
	Emp_Status,
	LOA_Start_Dt,
	Union_Ind,
	Date_FT,
	Acq_Cd,
	Sp_SSN,
	Elig_Config8,
	Acq_Dt,
	Sp_LastName,
	Sp_FirstName,
	Sp_MidInitial,
	Location_2,
	State_Worked,
	Jobcode_Desc,
	Bus_Unit,
	EE_Area,
	CA_Exempt_Identifier,
	Hire_Date,
	Term_Date,
	ErrorFlag,
	ActionFlag
)
SELECT 

	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordID,
	RecordType,
	LastName,
	FirstName,
	MidInitial,
	left(SSN,3) + '-' + substring(SSN,4,2) + '-' + right(SSN,4),
	Emplid,
	Address1,
	Address2,
	City,
	State,
	Zip,
	Location,
	Emp_DOB,
	Full_Part,
	FLSA,
	EmployeeSmoker,
	Ann_Earn,
	Sup_Vol,
	Sup_Cov_Eff_Dt,
	Sup_Cov_End_Dt,
	Sup_Sal_Mult,
	Sup_Prem,
	Sup_Sp_Vol,
	Sup_Sp_Cov_Eff_Dt,
	Sup_Sp_Cov_End_Dt,
	Sup_Sp_Prem,
	Sup_Sp_Smoker,
	Sup_Sp_DOB,
	Sup_Ch_Vol,
	Sup_Ch_Cov_Eff_Dt,
	Sup_Ch_Cov_End_Dt,
	Sup_Ch_Prem,
	Add_Vol,
	ADD_Cov_Eff_Dt,
	ADD_Cov_End_Dt,
	ADD_Sal_Mult,
	ADD_Prem,
	Pay_Freq,
	Bas_Vol,
	Bas_Cov_Eff_Dt,
	Bas_Cov_End_Dt,
	Bas_ADD_Vol,
	Bas_ADD_Cov_Eff_Dt,
	Bas_ADD_Cov_End_Dt,
	Emp_Status,
	LOA_Start_Dt,
	Union_Ind,
	Date_FT,
	Acq_Cd,
	Sp_SSN,
	Elig_Config8,
	Acq_Dt,
	Sp_LastName,
	Sp_FirstName,
	Sp_MidInitial,
	Location_2,
	State_Worked,
	Jobcode_Desc,
	Bus_Unit,
	EE_Area,
	CA_Exempt_Identifier,
	Hire_Date,
	Term_Date,
	ErrorFlag,
	ActionFlag

FROM 	DataInCVSCaremarkLife
WHERE 	mapjobsID = @intJobsID



DELETE FROM CVS_LTDSTD_DC

INSERT INTO CVS_LTDSTD_DC
(
	SSN,
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordID,
	RecordType,
	Empl_SSN,
	Emplid,
	Jobcode_Descr,
	Location,
	Location_Descr,
	Empl_Status,
	Empl_First_Name,
	Empl_Middle_Initial,
	Empl_Last_Name,
	Address1,
	Address2,
	City,
	State,
	State_Worked,
	Zip,
	Phone,
	Sex,
	Empl_Birthdate_YMD,
	Hire_Dt_YMD,
	Blank_21,
	Blank_22,
	Annual_Rate,
	FLSA_Class,
	STD_Coverage_Begin_Dt_YMD,
	LTD_Coverage_Begin_Dt_YMD,
	Paygroup,
	STD_Coverage_Begin_Dt_2_YMD,
	Supv_Name,
	Supv_Phone,
	Supv_Work_Email,
	Supv_Address1,
	Supv_Address2,
	Supv_City,
	Supv_State,
	Supv_Zip,
	EE_Area,
	EE_Region,
	EE_District,
	EE_Rx_Zone,
	Bus_Unit,
	GL_Pay_Type,
	Eck_Ind,
	Service_Dt,
	CA_Exempt_Identifier,
	STD_Coverage_Drop_Dt_YMD,
	LTD_Coverage_Drop_Dt_YMD,
	ErrorFlag,
	ActionFlag
)
SELECT 
	left(Empl_SSN,3) + '-' + substring(Empl_SSN,4,2) + '-' + right(Empl_SSN,4),
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordID,
	RecordType,
	Empl_SSN,
	Emplid,
	Jobcode_Descr,
	Location,
	Location_Descr,
	Empl_Status,
	Empl_First_Name,
	Empl_Middle_Initial,
	Empl_Last_Name,
	Address1,
	Address2,
	City,
	State,
	State_Worked,
	Zip,
	Phone,
	Sex,
	Empl_Birthdate_YMD,
	Hire_Dt_YMD,
	Blank_21,
	Blank_22,
	Annual_Rate,
	FLSA_Class,
	STD_Coverage_Begin_Dt_YMD,
	LTD_Coverage_Begin_Dt_YMD,
	Paygroup,
	STD_Coverage_Begin_Dt_2_YMD,
	Supv_Name,
	Supv_Phone,
	Supv_Work_Email,
	Supv_Address1,
	Supv_Address2,
	Supv_City,
	Supv_State,
	Supv_Zip,
	EE_Area,
	EE_Region,
	EE_District,
	EE_Rx_Zone,
	Bus_Unit,
	GL_Pay_Type,
	Eck_Ind,
	Service_Dt,
	CA_Exempt_Identifier,
	STD_Coverage_Drop_Dt_YMD,
	LTD_Coverage_Drop_Dt_YMD,
	ErrorFlag,
	ActionFlag
FROM 	DataInCVSCaremarkSTDLTD
WHERE 	mapjobsID = @intJobsID



RETURN


ERRORHANDLER:
	--Get the SP Name  
	SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN