CREATE PROCEDURE stage.sp_Update_Mapper_Data_PLIC
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	11/18/2002

History:	Hung Bui	11/18/2002	Created
			Hung Bui	Modified	06/12/2002
									Added code for PLIC [49] P01 Weekly Demographic feed [12]
									Set Null OrgDate values to Campus OrgFieldsValues for 2, & 3
									Set Null OrgField values to Campus OrgFieldsValues for 4, & 5
			Hung Bui	Modified	09/10/2002
									Added code for PLIC P01 6.2.4 implementation
									6.2.4	The interface will ignore class changes for any employee who is 
									in a retirement status in Campus and is on this feed in a retirement 
									status.  BAFF Retirement status codes that are used when determining if 
									class code should change are 3, 9 and 12.
			Hung Bui	Modified	09/10/2002
									Added code for PLIC P01 
									Changed Address Change Event Date to be Hire Date for all New Hires else 
									File Creation Date
			Hung Bui	Modified	10/24/2002
									6.2.3.1	Salary fields for all retirees, eepersonstatus code =3, will not be updated on this field.
									Salary 1 will contain Current Salary
									This salary is used to calculate/display the LTD benefit amount
									Salary 2 will contain Current Plan Year Benefit Salary 
									This salary is used to calculate Retiree Group Life and Weekly Indemnity costs and volumes. 
									Salary 3 will contain Next Year Plan Year Benefit Salary
									This salary is used to calculate Employee Group Life costs and volumes.
			Hung Bui		Modified	04/25/2003
										5.0
Notes:		

Sample:

exec 	sp_Update_Mapper_Data_PLIC 49, 12
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID = 	49
	SET @intJobsID = 		12	
*/


-- HTB CODECHANGE 20020612
-- Update Null OrgFieldsValues to Campus OrgFieldsValues 
-- Customization for PLIC P01 Weekly Demographic job
-- OrgDate2
UPDATE	P
SET		OrgDate2 = CP.OrgDate2
FROM	PersonOrgDateValue50 AS P
		INNER JOIN PersonOrgDateValueCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CP.OrgDate2 IS NOT NULL
AND		P.OrgDate2 IS NULL

-- OrgDate3
UPDATE	P
SET		OrgDate3 = CP.OrgDate3
FROM	PersonOrgDateValue50 AS P
		INNER JOIN PersonOrgDateValueCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CP.OrgDate3 IS NOT NULL
AND		P.OrgDate3 IS NULL

-- OrgField4ID
UPDATE	P
SET		OrgField4ID = CP.OrgField4ID
FROM	PersonOrgValue50 AS P
		INNER JOIN PersonOrgValueCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN camOrgFieldsValues31 AS OFV
			ON OFV.OrgFieldID = P.OrgField4ID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		OFV.OrgFieldValue = 'Not Applicable'	-- Not Applicable selection

-- OrgField5ID
UPDATE	P
SET		OrgField5ID = CP.OrgField5ID
FROM	PersonOrgValue50 AS P
		INNER JOIN PersonOrgValueCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN camOrgFieldsValues31 AS OFV
			ON OFV.OrgFieldID = P.OrgField5ID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		OFV.OrgFieldValue = 'Not Applicable'	-- Not Applicable selection

-- LeaveOfAbsenceReturnDate
UPDATE	P
SET		LeaveofAbsenceReturnDate = GETDATE()
FROM	Persons50 AS P
			INNER JOIN PersonsCampus AS CP ON CP.PersonsID = P.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CP.eePersonStatusID IN (4, 10)			-- Old status is LOA
AND		P.eePersonStatusID = 14					-- New status is Active
AND		P.LeaveofAbsenceReturnDate IS NULL		


-- HTB CODECHANGE 20020910
-- ignore class changes for any employee who is in a retirement status in Campus and is on this 
-- feed in a retirement status		
UPDATE	P
SET		eeClassID = CP.eeClassID,
		RetirementDate = CP.RetirementDate
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CP.eePersonStatusID IN (3, 9, 12)		-- Retirement statii
AND		P.eePersonStatusID IN (3, 9, 12)		-- Retirement statii


-- HTB CODECHANGE 20020910
UPDATE	P
SET		AddressChangeDate = HireDate
FROM	Persons50 AS P
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Null				-- New Hires


-- HTB CODECHANGE 20021024
-- Retiree
-- PersonOrgDateValue50
UPDATE	PODV
SET		OrgDate2 = CPODV.OrgDate2,
		OrgDate3 = CPODV.OrgDate3
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN PersonOrgDateValue50 AS PODV
			ON PODV.PersonsID = P.PersonsID
		INNER JOIN PersonOrgDateValueCampus AS CPODV 
			ON CPODV.PersonsID = PODV.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CP.eePersonStatusID IN (3, 9, 12)		-- Retirement statii
AND		P.eePersonStatusID IN (3, 9, 12)		-- Retirement statii


-- PersonOrgValue50
UPDATE	POV
SET		OrgField4ID = CPOV.OrgField4ID,      	--CCR -- Changed OrgField5 to 4 on the right side
		OrgField5ID = CPOV.OrgField5ID
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN PersonOrgValue50 AS POV
			ON POV.PersonsID = P.PersonsID
		INNER JOIN PersonOrgValueCampus AS CPOV 
			ON CPOV.PersonsID = POV.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CP.eePersonStatusID IN (3, 9, 12)		-- Retirement statii
AND		P.eePersonStatusID IN (3, 9, 12)		-- Retirement statii


-- Salary for Retirement statii
UPDATE	PSV
SET		Salary1Value = CPSV.Salary1Value,
		Salary2Value = CPSV.Salary2Value,
		Salary3Value = CPSV.Salary3Value,
		Salary4Value = CPSV.Salary4Value,
		Salary5Value = CPSV.Salary5Value,
		Salary6Value = CPSV.Salary6Value,
		Salary7Value = CPSV.Salary7Value
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN PersonSalaryValue50 AS PSV
			ON PSV.PersonsID = P.PersonsID
		INNER JOIN PersonSalaryValueCampus AS CPSV
			ON CPSV.PersonsID = PSV.CampusPersonsID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CP.eePersonStatusID IN (3, 9, 12)		-- Retirement statii
AND		P.eePersonStatusID IN (3, 9, 12)		-- Retirement statii


-- Salary for employee in LTD Class 8 or 9
UPDATE	PSV
SET		Salary1Value = CPSV.Salary1Value,
		Salary2Value = CPSV.Salary2Value,
		Salary3Value = CPSV.Salary3Value,
		Salary4Value = CPSV.Salary4Value,
		Salary5Value = CPSV.Salary5Value,
		Salary6Value = CPSV.Salary6Value,
		Salary7Value = CPSV.Salary7Value
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP 
			ON CP.PersonsID = P.CampusPersonsID
		INNER JOIN PersonSalaryValue50 AS PSV
			ON PSV.PersonsID = P.PersonsID
		INNER JOIN PersonSalaryValueCampus AS CPSV
			ON CPSV.PersonsID = PSV.CampusPersonsID
		INNER JOIN camClasses AS Class
			ON Class.eeClassID = P.eeClassID
WHERE	P.mapEmployersID = @intEmployersID
AND		P.mapJobsID = @intJobsID
AND		P.CampusPersonsID IS Not Null			-- Existing records only
AND		CAST(Class.EmployerKey AS int) IN (8, 9)	-- LTD classes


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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
