create procedure stage.sp_Change_Mark_BAFF_EM_Campus_ChangeFlags
		(	
			@intEmployersID 				int,
			@intJobsID 						int,
			@intLoadLogID					int
		)
			     
/******************************************************************
Purpose :   This will Mark the Records in the BAFF EM tables for Campus processing
			
		
Inputs  :   EmployersId		@intEmployersID 
			JobID			@intJobsID 
					
Returns :   None

Authors :	Richard W Collins		04/15/2009	TD #3444 (BAEDI) and ITG #102768

Example:	


DECLARE 	@intEmployersID 		int,
			@intJobsID 				int,
			@intLoadLogID			int

SELECT		@intEmployersID 		=	131,
			@intJobsID 				=	1305,
			@intLoadLogID			=	-1
		
		
EXEC sp_Change_Mark_BAFF_EM_Campus_ChangeFlags			@intEmployersID, 
														@intJobsID, 
													
*******************************************************************/

AS

SET NOCOUNT ON



DECLARE @intLogLoadID				int

DECLARE	@intError					int
DECLARE	@varMessage					varchar(255)
DECLARE	@varSPName					varchar(50)

DECLARE @varStoredProc				varchar(200)
DECLARE @varLogMsg					varchar(200)

/*
DECLARE @intEmployersID 		int,
		@intJobsID 				int,
		@intLoadLogID

SELECT	@intEmployersID 		=	131,
		@intJobsID 				=	1305,
		@intLoadLogID
		
*/

SET @varStoredProc = 'sp_Change_Mark_BAFF_EM_Campus_ChangeFlags'



SET @varLogMsg = 'Marked Identical Records for Persons Table'

UPDATE	P
SET		ChangeFlag = 'P'
FROM	Persons50 P	
		INNER JOIN PersonsCampus PC
			ON 		P.mapJobsID								=	PC.mapJobsID
			AND		P.SSN 									= 	PC.SSN
			AND 	P.EmployersLocationID 					= 	PC.EmployersLocationID
			AND 	P.eeSalutationID 						= 	PC.eeSalutationID
			AND 	P.FirstName 							= 	PC.FirstName
			AND 	ISNULL(P.MiddleName,'')					= 	ISNULL(PC.MiddleName,'')
			AND 	P.LastName 								= 	PC.LastName
			AND 	ISNULL(P.NameSuffix,'')					= 	ISNULL(PC.NameSuffix,'')
			AND 	P.eeGenderID 							= 	PC.eeGenderID
			AND 	ISNULL(P.TaxID,'')						= 	ISNULL(PC.TaxID,'')
			AND 	P.DateOfBirth 							= 	PC.DateOfBirth
			AND 	P.eeMaritalStatusID 					= 	PC.eeMaritalStatusID
			AND 	ISNULL(P.Title,'')						= 	ISNULL(PC.Title,'')
			AND 	ISNULL(P.Department,'')					= 	ISNULL(PC.Department,'')
			AND 	ISNULL(P.Address,'')					= 	ISNULL(PC.Address,'')
			AND 	ISNULL(P.Address2,'')					= 	ISNULL(PC.Address2,'')
			AND 	ISNULL(P.City,'')						= 	ISNULL(PC.City,'')
			AND 	ISNULL(P.State,'')						= 	ISNULL(PC.State,'')
			AND 	ISNULL(P.Zip,'') 						= 	ISNULL(PC.Zip,'')
			AND		ISNULL(P.County,'')						=	ISNULL(PC.County,'')
			AND 	ISNULL(P.Country,'') 					= 	ISNULL(PC.Country,'')
			AND 	ISNULL(P.HomePhone,'') 					= 	ISNULL(PC.HomePhone,'')
			AND 	ISNULL(P.WorkPhone,'') 					= 	ISNULL(PC.WorkPhone,'')
			AND 	ISNULL(P.CellularPhone,'') 				= 	ISNULL(PC.CellularPhone,'')
			AND 	ISNULL(P.Fax,'') 						= 	ISNULL(PC.Fax,'')
			AND 	ISNULL(P.Email,'') 						= 	ISNULL(PC.Email,'')
			AND		ISNULL(P.OccupationCode,'')				=	ISNULL(PC.OccupationCode,'')
			AND		ISNULL(P.OverrideEligibilityFlag,'')	=	ISNULL(PC.OverrideEligibilityFlag,'')
			AND		ISNULL(P.OverrideZip,'')				=	ISNULL(PC.OverrideZip,'')
			AND		ISNULL(P.OverrideState,'')				=	ISNULL(PC.OverrideState,'')
			AND		ISNULL(P.HandicapStatus,'')				=	ISNULL(PC.HandicapStatus,'')
			AND 	ISNULL(P.eeClassID,'') 					= 	ISNULL(PC.eeClassID,'')
			AND 	ISNULL(P.eePersonStatusID,'') 			= 	ISNULL(PC.eePersonStatusID,'')
			AND 	ISNULL(P.PayCycleID,'') 				= 	ISNULL(PC.PayCycleID,'')
			AND 	ISNULL(P.HoursWorkedPerWeek,'') 		= 	ISNULL(PC.HoursWorkedPerWeek,'')
			AND 	ISNULL(P.PayCheckFreq,'') 				= 	ISNULL(PC.PayCheckFreq,'')
			AND 	ISNULL(P.HireDate,'') 					= 	ISNULL(PC.HireDate,'')
			AND 	ISNULL(P.LocationChangeDate,'') 		= 	ISNULL(PC.LocationChangeDate,'')
			AND 	ISNULL(P.AddressChangeDate,'') 			= 	ISNULL(PC.AddressChangeDate,'')
			AND 	ISNULL(P.AdjustedHireDate,'')			= 	ISNULL(PC.AdjustedHireDate,'')
			AND 	ISNULL(P.TerminationDate,'') 			= 	ISNULL(PC.TerminationDate,'')
			AND 	ISNULL(P.RetirementDate,'') 			= 	ISNULL(PC.RetirementDate,'')
			AND 	ISNULL(P.LeaveofAbsenceDate,'') 		= 	ISNULL(PC.LeaveofAbsenceDate,'')
			AND 	ISNULL(P.LTDDate,'') 					= 	ISNULL(PC.LTDDate,'')
			AND 	ISNULL(P.LTDReturnDate,'') 				= 	ISNULL(PC.LTDReturnDate,'')
			AND 	ISNULL(P.DeathDate,'') 					= 	ISNULL(PC.DeathDate,'')
			AND 	ISNULL(P.ClassDate,'') 					= 	ISNULL(PC.ClassDate,'')
			AND 	ISNULL(P.EmployerKey,'') 				= 	ISNULL(PC.EmployerKey,'')
			AND 	ISNULL(P.LeaveOfAbsenceReason,'') 		= 	ISNULL(PC.LeaveOfAbsenceReason,'')
			AND 	ISNULL(P.TerminationReason,'') 			= 	ISNULL(PC.TerminationReason,'')
			AND 	ISNULL(P.MedicareABeginDate,'') 		= 	ISNULL(PC.MedicareABeginDate,'')
			AND 	ISNULL(P.MedicareAEndDate,'') 			= 	ISNULL(PC.MedicareAEndDate,'')
			AND 	ISNULL(P.MedicareBBegindate,'') 		= 	ISNULL(PC.MedicareBBegindate,'')
			AND 	ISNULL(P.MedicareBEndDate,'') 			= 	ISNULL(PC.MedicareBEndDate,'')
			AND 	ISNULL(P.MedicareNumber,'') 			= 	ISNULL(PC.MedicareNumber,'')
			AND 	ISNULL(P.IVRPin,'') 					= 	ISNULL(PC.IVRPin,'')
WHERE 	P.mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


SET @varLogMsg = 'Marked Identical Records for PersonInfoValue Table'

UPDATE	PIV
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
		INNER JOIN PersonInfoValue50 PIV
			ON PIV.PersonsID = P.PersonsID
		INNER JOIN PersonInfoValueCampus PIVC
			ON 		P.mapJobsID								=	PIVC.mapJobsID
			AND		PC.PersonsID 							= 	PIVC.PersonsID
			AND 	ISNULL(PIV.InfoField1,'')				= 	ISNULL(PIVC.InfoField1,'')
			AND 	ISNULL(PIV.InfoField2,'')				= 	ISNULL(PIVC.InfoField2,'')
			AND 	ISNULL(PIV.InfoField3,'')				= 	ISNULL(PIVC.InfoField3,'')
			AND 	ISNULL(PIV.InfoField4,'')				= 	ISNULL(PIVC.InfoField4,'')
			AND 	ISNULL(PIV.InfoField5,'')				= 	ISNULL(PIVC.InfoField5,'')
			AND 	ISNULL(PIV.InfoField6,'')				= 	ISNULL(PIVC.InfoField6,'')
			AND 	ISNULL(PIV.InfoField7,'')				= 	ISNULL(PIVC.InfoField7,'')
			AND 	ISNULL(PIV.InfoField8,'')				= 	ISNULL(PIVC.InfoField8,'')
WHERE 	P.mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	

SET @varLogMsg = 'Marked Identical Records for PersonSalaryValue Table'

UPDATE	PSV
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = P.PersonsID
		INNER JOIN PersonSalaryValueCampus PSVC
			ON 		PC.PersonsID 							= 	PSVC.PersonsID
			AND 	ISNULL(PSV.Salary1Value,'0')			= 	ISNULL(PSVC.Salary1Value,'0')
			AND 	ISNULL(PSV.Salary2Value,'0')			= 	ISNULL(PSVC.Salary2Value,'0')
			AND 	ISNULL(PSV.Salary3Value,'0')			= 	ISNULL(PSVC.Salary3Value,'0')
			AND 	ISNULL(PSV.Salary4Value,'0')			= 	ISNULL(PSVC.Salary4Value,'0')
			AND 	ISNULL(PSV.Salary5Value,'0')			= 	ISNULL(PSVC.Salary5Value,'0')
			AND 	ISNULL(PSV.Salary6Value,'0')			= 	ISNULL(PSVC.Salary6Value,'0')
			AND 	ISNULL(PSV.Salary7Value,'0')			= 	ISNULL(PSVC.Salary7Value,'0')
WHERE 	P.mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1



SET @varLogMsg = 'Marked Identical Records for PersonOrgValue Table'

UPDATE	POV
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
		INNER JOIN PersonOrgValue50 POV
			ON POV.PersonsID = P.PersonsID
		INNER JOIN PersonOrgValueCampus POVC
			ON 		PC.PersonsID 						= 	POVC.PersonsID
			AND 	ISNULL(POV.OrgField1ID,0)			= 	ISNULL(POVC.OrgField1ID,0)
			AND 	ISNULL(POV.OrgField2ID,0)			= 	ISNULL(POVC.OrgField2ID,0)
			AND 	ISNULL(POV.OrgField3ID,0)			= 	ISNULL(POVC.OrgField3ID,0)
			AND 	ISNULL(POV.OrgField4ID,0)			= 	ISNULL(POVC.OrgField4ID,0)
			AND 	ISNULL(POV.OrgField5ID,0)			= 	ISNULL(POVC.OrgField5ID,0)
			AND 	ISNULL(POV.OrgField6ID,0)			= 	ISNULL(POVC.OrgField6ID,0)
			AND 	ISNULL(POV.OrgField7ID,0)			= 	ISNULL(POVC.OrgField7ID,0)
			AND 	ISNULL(POV.OrgField8ID,0)			= 	ISNULL(POVC.OrgField8ID,0)
			AND 	ISNULL(POV.OrgField9ID,0)			= 	ISNULL(POVC.OrgField9ID,0)
WHERE 	P.mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
	
SET @varLogMsg = 'Marked Identical Records for PersonOrgDateValue Table'

UPDATE	POV
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN PersonsCampus PC
			ON PC.SSN = P.SSN
		INNER JOIN PersonOrgDateValue50 POV
			ON POV.PersonsID = P.PersonsID
		INNER JOIN PersonOrgDateValueCampus POVC
			ON 		PC.PersonsID 					= 	POVC.PersonsID
			AND 	ISNULL(POV.OrgDate1,0)			= 	ISNULL(POVC.OrgDate1,0)
			AND 	ISNULL(POV.OrgDate2,0)			= 	ISNULL(POVC.OrgDate2,0)
			AND 	ISNULL(POV.OrgDate3,0)			= 	ISNULL(POVC.OrgDate3,0)
			AND 	ISNULL(POV.OrgDate4,0)			= 	ISNULL(POVC.OrgDate4,0)
			AND 	ISNULL(POV.OrgDate5,0)			= 	ISNULL(POVC.OrgDate5,0)
WHERE 	P.mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
/*****************************
	Log Exit
*****************************/
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Completed Marking All Change Flags', 1


RETURN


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
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
