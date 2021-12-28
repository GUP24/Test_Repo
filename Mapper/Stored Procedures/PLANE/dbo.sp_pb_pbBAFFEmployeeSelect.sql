CREATE PROCEDURE stage.sp_pb_pbBAFFEmployeeSelect
 @intEmployersID as Int ,
 @intJobsID as Int,
 @intFileLoadLogID as Int

AS  

/******************************************************************
Purpose :	This Proc will run insert into the DataOutpbBAFFEmployees 
			table from the Plane.biz.
			

Inputs  :   EmployersID
			JobsID
			FileLoadLogID
		
Returns :   None

Authors	:	Gopala				10/30/2008

History:	
			
Notes:		
******************************************************************/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 10004
	SET @intJobsID 				= 1188
	SET	@intFileLoadLogID		= -1
*/

DECLARE @varSPName 				varchar(200)
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
  
DECLARE @varStoredProc		varchar(200)
SET @varStoredProc = 'sp_pb_pbBAFFEmployeeSelect'

SET NOCOUNT ON

INSERT INTO DataOutpbBAFFEmployees
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
--		[RecordID],
		[PersonsID],
--		[PersonsMapperID],
--		[DependentsMapperID],
--		[MapperID],
		[RecordType],
		[LocationName],
--		[SalutationID],
		[FirstName],
		[MiddleName],
		[LastName],
		[Gender],
		[SSN],
		[DateOfBirth],
		[MaritalStatusID],
--		[JobTitle],
		[Address],
		[Address2],
		[City],
		[State],
		[ZipCode],
--		[ZipCodeExtension],
--		[HomePhone],
--		[WorkPhone],
--		[CellularPhone],
--		[Fax],
--		[Email],
		[ClassID],
		[PersonStatusID],
		[PayCycleID],
		[HireDate],
--		[AdjustedHireDate],
--		[TerminationDate],
--		[RetirementDate],
--		[LOADate],
--		[DeathDate],
		[ClassDate],
		[EmployerKey],
--		[OrgField1],
--		[OrgField2],
--		[OrgField3],
--		[OrgField4],
--		[OrgField5],
		[OrgField6],
		[OrgField7],
		[OrgField8],
--		[OrgField9],
		[Salary1Value],
		[Salary2Value],
--		[Salary3Value],
		[OrgDate1],
		[OrgDate2],
--		[OrgDate3],
--		[OrgDate4],
--		[OrgDate5],
--		[COBRAFlag],
--		[County],
--		[Country],
--		[HCEFlag],
--		[TerminationReason],
--		[HandicapStatus],
		[AddressChangeDate],
--		[LOAReason],
--		[LOAReturnDate],
--		[MedicareABeginDate],
--		[MedicareAEndDate],
--		[MedicareBBeginDate],
--		[MedicareBEndDate],
--		[MedicareNumber],
--		[MedicareReason],
		[InfoField1],
		[InfoField2],
		[InfoField3],
		[InfoField4],
		[InfoField5],
		[InfoField6],
		[InfoField7],
		[InfoField8],
--		[IVRPin],
		[LocationChangeDate],
--		[LTDDate],
--		[LTDReturnDate],
--		[OverrideEligibilityFlag],
--		[OverrideZip],
--		[OverrideState],
--		[DataChangeDate],
--		[InitialUserName],
--		[InitialPassword],
--		[NameSuffix],
		[BirthState],
--		[Department],
--		[OccupationCode],
		[HoursWorkedPerWeek],
		[PayCheckFreq]
--		[Salary4Value],
--		[Salary5Value],
--		[Salary6Value],
--		[Salary7Value],
--		[ErrorFlag],
--		[ActionFlag] 
)
  
SELECT   
	@intEmployersID,
	@intJobsID,
	@intFileLoadLogID,
	P.PersonID,							--[PersonsID]
  	'EM',								--[RecordType]
  	EL.LocationDesc, 					--[LocationName]
  	P.FName,  							--[FirstName]
  	P.MName,  							--[MiddleName]
  	P.LName,  							--[LastName]
  	CASE
  		WHEN P.Gender in ('M', '1') THEN '1' 
  		WHEN P.Gender in ('F', '2') THEN '2'
  		ELSE '0'
  	END,								--[Gender]
  	P.SSN,  							--[SSN]
  	CONVERT(varchar, CAST(P.DateOfBirth as datetime),101) AS DateOfBirth,  		--[DateOfBirth]

	CASE MS.MaritalStatusDesc			--[MaritalStatusID],
		WHEN '' THEN '0'
		WHEN 'Unknown' THEN '0'
		WHEN 'N/A' THEN '0'
		WHEN 'Single' THEN '1'
		WHEN 'Married' THEN '2'
		WHEN 'Divorced' THEN '3'
		WHEN 'Separated' THEN '4'
		WHEN 'Widow' THEN '5'
		WHEN 'Legally Separated' THEN '6' 
	END,								--[MaritalStatusID]
	P.Address1,							--[Address],
	P.Address2,							--[Address2],
	P.City,								--[City],
	P.State,							--[State],
	P.Zip,								--[ZipCode],
 	P.ClassID, 							--[ClassID],
 	'14',								--[PersonStatusID],
 	CASE PF.NbrPayPeriods
 		WHEN '1'  THEN '0'
 		WHEN '4'  THEN '20'
 		WHEN '12' THEN '30'
 		WHEN '24' THEN '50'
 		WHEN '26' THEN '60'
 		WHEN '52' THEN '70'
 		ELSE '80'
 	END, 								--[PayCycleID]
 
 
 	CONVERT(varchar, CAST(P.DateOfHire as datetime),101),  		--[HireDate],
	CONVERT(varchar, CAST(P.DataChangeDate as datetime),101), 	--[ClassDate]  
	P.EmployeeNumber,					--[EmployerKey]
	P.ElectionStatusID,					--[OrgField6ID]
  	ISNULL(SIS.InterviewStatusID, P.InterviewStatusID),	--[OrgField7ID]
	P.LocationInfo	,					--[OrgField8ID]
  	Cast(P.Salary as varchar(20)),		--[Salary1Value]
  	Cast(P.Bonus as varchar(20)),		--[Salary2Value]
  	CASE SBS.SignatureDateTime   
  	 	WHEN null then '0'   
   		ELSE CONVERT(varchar, CAST(SBS.SignatureDateTime as datetime),101)  
  		END AS BEASignatureDate,  		--[OrgDate1]
	CONVERT(varchar, CAST(P.DataChangeDate as datetime),101), 	--[OrgDate2]  
   	CONVERT(varchar, CAST(P.DateOfHire as datetime),101),  --[AddressChangeDate],
  	P.Duties, 							--[InfoField1],
  	P.PayType,							--[InfoField2],
  	P.EmploymentTypeID,					--[InfoField3],
 	P.Shift,							--[InfoField4],
  	P.BillUnit,							--[InfoField5],
	PIV.InfoField1,						--[InfoField6],
	PIV.InfoField2,						--[InfoField7],
	PIV.InfoField3,						--[InfoField8],
   	CONVERT(varchar, CAST(P.DateOfHire as datetime),101),  --[LocationChangeDate],
	Case P.BirthState 
		WHEN null then 'XX' 
		WHEN '' then 'XX' 
		ELSE P.BirthState 
		END as BirthState, 				--[BirthState]
 	P.HoursPerWeek, 					--[HoursWorkedPerWeek]
 	PF.NbrPayPeriods 					--[PayCheckFreq]
 
FROM  pbPerson P  
  JOIN pbEmployerClass C    					on  P.EmployerID     	=  C.EmployerID  
              								and P.ClassID        	=  C.ClassID  
  JOIN pbUPCPayFrequency PF    				on  C.PayFrequencyID  	=  PF.PayFrequencyID  
  JOIN pbUPCMaritalStatus MS   				on  P.MaritalStatusID   =  MS.MaritalStatusID  
  JOIN pbEmployerLocation el    				on  el.employerid   	=  p.employerid  
           									and el.locationid   	=  p.locationid   
  LEFT JOIN pbPersonInfoValue	 PIV 		on  P.EmployerID   		=  PIV.EmployerID  
          				 					and P.PersonID    		=  PIV.PersonID  
  LEFT JOIN pbSelectionBEASignature SBS 		on  P.EmployerID   		=  SBS.EmployerID  
          				 					and P.PersonID    		=  SBS.PersonID  
           									and SBS.DocumentTypeID  =  32  
  LEFT JOIN pbSelectionInterviewStatus SIS 	on  P.EmployerID   		=  SIS.EmployerID  
          				 					and P.PersonID    		=  SIS.PersonID  
 
WHERE  	P.mapEmployersID 	= @intEmployersID  
AND		P.mapJobsID			= @intJobsID
  
IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END

/***************************************************************
Update OrgFields 1 - 5 
****************************************************************/

CREATE TABLE #tmpCG (RecID INT IDENTITY, CensusGroupID VARCHAR(10))

INSERT INTO #tmpCG (CensusGroupID) 
SELECT DISTINCT CensusGroupID
FROM pbEmployerCensusGroupValue
ORDER BY 1 

UPDATE D
SET OrgField1 = C.CensusGroupValueID
FROM DataOutpbBAFFEmployees D
INNER JOIN pbPersonCensusGroupValue C ON D.PersonsID = C.PersonID
INNER JOIN  #tmpCG t ON C.CensusGroupID = t.CensusGroupID
AND T.RecID=1

UPDATE D
SET OrgField2 = C.CensusGroupValueID
FROM DataOutpbBAFFEmployees D
INNER JOIN pbPersonCensusGroupValue C ON D.PersonsID = C.PersonID
INNER JOIN  #tmpCG t ON C.CensusGroupID = t.CensusGroupID
AND T.RecID=2

UPDATE D
SET OrgField3 = C.CensusGroupValueID
FROM DataOutpbBAFFEmployees D
INNER JOIN pbPersonCensusGroupValue C ON D.PersonsID = C.PersonID
INNER JOIN  #tmpCG t ON C.CensusGroupID = t.CensusGroupID
AND T.RecID=3

UPDATE D
SET OrgField4 = C.CensusGroupValueID
FROM DataOutpbBAFFEmployees D
INNER JOIN pbPersonCensusGroupValue C ON D.PersonsID = C.PersonID
INNER JOIN  #tmpCG t ON C.CensusGroupID = t.CensusGroupID
AND T.RecID=4

UPDATE D
SET OrgField5 = C.CensusGroupValueID
FROM DataOutpbBAFFEmployees D
INNER JOIN pbPersonCensusGroupValue C ON D.PersonsID = C.PersonID
INNER JOIN  #tmpCG t ON C.CensusGroupID = t.CensusGroupID
AND T.RecID=5

DROP TABLE #tmpCG

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOut BAFF 6.6 1 Extract'
			WHEN 2 THEN 'Error There was a Problem performing the DataOut BAFF 6.6 2 Extract'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
