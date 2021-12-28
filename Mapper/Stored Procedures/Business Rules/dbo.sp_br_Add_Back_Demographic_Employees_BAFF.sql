CREATE PROCEDURE stage.sp_br_Add_Back_Demographic_Employees_BAFF
	(
		@intEmployersID					as 	int,
		@intJobsID 						as 	int,
		@intFileLoadLogID				as 	int,
		@intTestMode					as 	int
	)


AS

/******************************************************************
Purpose :	This Proc will Add back Employees from the DataInEmployee file
			when there is a Dependent record in BAFFInDependents with no
			corresponding BAFFInEmployee record. 
			
			Using a mapFileLoadLogID provided to gather data from the History Table
			and a Source InTable 
			

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala					  	09/02/2008	TD #2999 (BAEDI) 

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

EXEC	sp_br_Add_Back_Demographic_Employees_BAFF	nnn, nnn
*******************************************************************/

DECLARE	@intError				int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@intmapFileLoadLogID	int
DECLARE	@intPrevLoadLogID		int
DECLARE	@intmaxFileLoadLogID	int
DECLARE	@intDeleteLoadLogID		int
DECLARE @intLogHistory			int 

DECLARE @SQL 					varchar(1000)
DECLARE @SQL1 					nvarchar(1000)
DECLARE @paramdef 				nvarchar(1000)


/*
DECLARE	@intEmployersID 				int,
		@intJobsID 						int,
		@intFileLoadLogID				int, 
		@intTestMode					int,
		@vcSourceInTableName			varchar(255),
		@vcTableName					varchar(255),
		@vcArchiveTableName				varchar(255),
		@vcArchiveHistoryTableName		varchar(255),
		@vcMapperID						varchar(50)

SELECT	@intEmployersID 				=	xx, 
		@intJobsID 						=	xxx,
		@intFileLoadLogID				=	xxxxx,
		@intTestMode					=	0
		@vcSourceInTableName			=	'BAFFInEmployees',
		@vcTableName					=	'DataInBAFFEmployees',
		@vcArchiveTableName				=	'ArchiveDataInBAFFEmployees',
		@vcArchiveHistoryTableName		=	'ArchiveDataInBAFFEmployeesHistory',
		@vcMapperID						=	'SSN'
*/



/******************************************************************
	Mark Records that will be UPDATED in Campus
******************************************************************/
INSERT INTO BAFFInEmployees
(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		PersonsMapperID,
		DependentsMapperID,
		RecordType,
		EmployersLocationName,
		SalutationID,
		FirstName,
		MiddleName,
		LastName,
		GenderID,
		SSN,
		DateOfBirth,
		MaritalStatusID,
		Title,
		Address,
		Address2,
		City,
		State,
		Zip,
		ZipExt,
		HomePhone,
		WorkPhone,
		CellularPhone,
		Fax,
		Email,
		ClassID,
		PersonStatusID,
		PayCycleID,
		HireDate,
		AdjustedHireDate,
		TerminationDate,
		RetirementDate,
		LeaveofAbsenceDate,
		DeathDate,
		ClassDate,
		EmployerKey,
		OrgField1ID,
		OrgField2ID,
		OrgField3ID,
		OrgField4ID,
		OrgField5ID,
		OrgField6ID,
		OrgField7ID,
		OrgField8ID,
		OrgField9ID,
		Salary1Value,
		Salary2Value,
		Salary3Value,
		OrgDate1,
		OrgDate2,
		OrgDate3,
		OrgDate4,
		OrgDate5,
		COBRAFlag,
		County,
		Country,
		HCEFlag,
		TerminationReason,
		HandicapStatus,
		AddressChangeDate,
		LeaveOfAbsenceReason,
		LeaveOfAbsenceReturnDate,
		MedicareABeginDate,
		MedicareAEndDate,
		MedicareBBeginDate,
		MedicareBEndDate,
		MedicareNumber,
		MedicareReason,
		InfoField1,
		InfoField2,
		InfoField3,
		InfoField4,
		InfoField5,
		InfoField6,
		InfoField7,
		InfoField8,
		IVRPin,
		LocationChangeDate,
		LTDDate,
		LTDReturnDate,
		OverrideEligibilityFlag,
		OverrideZip,
		OverrideState,
		DataChangeDate,
		InitialUserName,
		InitialPassword,
		NameSuffix,
		BirthState,
		Department,
		OccupationCode,
		HoursWorkedPerWeek,
		PayCheckFreq,
		Salary4Value,
		Salary5Value,
		Salary6Value,
		Salary7Value,
		EmployeeID,
		ErrorFlag,
		ActionFlag

)

SELECT 
		EM.mapEmployersID,
		EM.mapJobsID,
		EM.mapFileLoadLogID,
		EM.PersonsID,
		EM.PersonsMapperID,
		EM.DependentsMapperID,
		EM.RecordType,
		EM.EmployersLocationName,
		EM.SalutationID,
		EM.FirstName,
		EM.MiddleName,
		EM.LastName,
		EM.GenderID,
		EM.SSN,
		EM.DateOfBirth,
		EM.MaritalStatusID,
		EM.Title,
		EM.Address,
		EM.Address2,
		EM.City,
		EM.State,
		EM.Zip,
		EM.ZipExt,
		EM.HomePhone,
		EM.WorkPhone,
		EM.CellularPhone,
		EM.Fax,
		EM.Email,
		EM.ClassID,
		EM.PersonStatusID,
		EM.PayCycleID,
		EM.HireDate,
		EM.AdjustedHireDate,
		EM.TerminationDate,
		EM.RetirementDate,
		EM.LeaveofAbsenceDate,
		EM.DeathDate,
		EM.ClassDate,
		EM.EmployerKey,
		EM.OrgField1ID,
		EM.OrgField2ID,
		EM.OrgField3ID,
		EM.OrgField4ID,
		EM.OrgField5ID,
		EM.OrgField6ID,
		EM.OrgField7ID,
		EM.OrgField8ID,
		EM.OrgField9ID,
		EM.Salary1Value,
		EM.Salary2Value,
		EM.Salary3Value,
		EM.OrgDate1,
		EM.OrgDate2,
		EM.OrgDate3,
		EM.OrgDate4,
		EM.OrgDate5,
		EM.COBRAFlag,
		EM.County,
		EM.Country,
		EM.HCEFlag,
		EM.TerminationReason,
		EM.HandicapStatus,
		EM.AddressChangeDate,
		EM.LeaveOfAbsenceReason,
		EM.LeaveOfAbsenceReturnDate,
		EM.MedicareABeginDate,
		EM.MedicareAEndDate,
		EM.MedicareBBeginDate,
		EM.MedicareBEndDate,
		EM.MedicareNumber,
		EM.MedicareReason,
		EM.InfoField1,
		EM.InfoField2,
		EM.InfoField3,
		EM.InfoField4,
		EM.InfoField5,
		EM.InfoField6,
		EM.InfoField7,
		EM.InfoField8,
		EM.IVRPin,
		EM.LocationChangeDate,
		EM.LTDDate,
		EM.LTDReturnDate,
		EM.OverrideEligibilityFlag,
		EM.OverrideZip,
		EM.OverrideState,
		EM.DataChangeDate,
		EM.InitialUserName,
		EM.InitialPassword,
		EM.NameSuffix,
		EM.BirthState,
		EM.Department,
		EM.OccupationCode,
		EM.HoursWorkedPerWeek,
		EM.PayCheckFreq,
		EM.Salary4Value,
		EM.Salary5Value,
		EM.Salary6Value,
		EM.Salary7Value,
		EM.EmployeeID,
		EM.ErrorFlag,
		'C'
FROM	DataInBAFFEmployees AS EM
		INNER JOIN DataInBAFFDependents DE
			ON 	EM.[mapJobsID]	=	DE.[mapJobsID]
			AND EM.[SSN] 		= 	DE.[EmployeeSSN]
			AND DE.[ActionFlag]	IS NOT NULL
WHERE	EM.[mapJobsID] 			=	@intJobsID
AND		EM.[ActionFlag]	IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END



RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error! Insert into BAFFInEmployees'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
