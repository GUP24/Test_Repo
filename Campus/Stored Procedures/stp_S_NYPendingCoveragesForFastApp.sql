
/**********************************************************************************************************************************************  
  --ProcedureName : stp_S_NYPendingCoveragesForFastApp  
   -- Purpose : This stored procedure returns a list of pending coverages for Next Year used for FastApp Processing  
   -- Notes : { special notes like Spec--ID \ Request ID\TD# for this procedure }  
   -- Created By :  Niraj  
   -- Created On :  02/11/2010  
   
   -- Modifications:  
    
  Date   Name   Description  
 { date modified} { developer name} { description of the modification, include TD#\spec ID if any}  
    02/26/2010		Niraj				Added extra Cloumns required in Campus
	03/02/2010		Niraj				Added person SSN,DOB and Dependent SSN,DOB
 **********************************************************************************************************************************************/  
  
/****** Object:  StoredProcedure [stage].[stp_S_NYPendingCoveragesForFastApp]    Script Date: 02/11/2010 04:16:09 ******/  
 CREATE PROCEDURE [stage].[stp_S_NYPendingCoveragesForFastApp]  
  @intPersonID int  
 AS  
   
 BEGIN  
  SET NOCOUNT ON  
   
 Select 	ppc.*,pr.ProductName,pr.FastAppProductType,ppc.OptionsID,op.OptionName,
			ppc.Volume as TotalVolume,
			(ppc.Volume - nypc.Volume) as UnderwritingVolume,
			ppc.CoverageChangeDate,
			ppc.eeEventID, 
			ppc.EventDate,
			eeV.FastAppApplicationType,  
			op.PolicyNumber as PolicyNumber1,op.GroupNumber as DivisionNumber,
			op.PolicyNumber2 as PolicyNumber2,
			e.[Name] as EmployerName,
			el.Address + ISNULL(el.Address2,'') as StreetAddress, --if address 1 and address 2 concat, take care of null values
			el.City as EmployerCity,
			el.State as EmployerState,
			el.Zip as EmployerZip,
			g.GenderName as Gender,
			p.FirstName as EEFirstName,
			p.MiddleName as EEMiddleName,
			p.LastName as EELastName,
			p.Address + ISNULL(p.Address2,'') as EEStreetAddress,
			p.City as EECity,
			p.State as EEState,
			p.Zip as EEZip,
			ISNULL(p.WorkPhone,'') as EEWorkPhone,
			p.HireDate,p.OccupationCode,
			p.SSN as EESSN,p.DateOfBirth as EEDateOfBirth,
			psv.Salary1value as PersonSalary,
			pai.Height,pai.Weight,p.BirthState,
			
			d.eeDependentRelationID, --
			eeDR.RelationShipName as RelationShipType,
			
			
				d.Address + ISNULL(d.Address2,'') as DependentStreetAddress,
				d.City as DepCity,
				d.State as DepState,
				d.Zip as DepZiP,
				d.SSN as DepSSN,d.DateOfBirth as DepDateOfBirth

	from NextYearPendingPersCoverage ppc
		INNER JOIN NextYearProducts pr ON ppc.ProductsID = pr.ProductsID
		INNER JOIN NextYearOptions op ON ppc.OptionsID = op.OptionsID
		INNER JOIN EmployersEvents ee ON ppc.eeEventID = ee.eeEventsID and ppc.EmployersID = ee.EmployersID
		INNER JOIN eeEvents eeV ON ee.eeEventsID = eeV.eeEventsID
		INNER JOIN NextYearPersonCoverage nypc ON nypc.PersonsCoverageID = ppc.PersonsCoverageID
		INNER JOIN Employers e ON ppc.EmployersID = e.EmployersID
		INNER JOIN Persons p ON p.PersonsID = ppc.PersonsID
		INNER JOIN EmployersLocation el ON el.EmployersLocationID = p.EmployersLocationID
		INNER JOIN eeGender g ON p.eeGenderID = g.eeGenderID
		INNER JOIN PersonSalaryValue psv on psv.PersonsID = ppc.PersonsID
		LEFT OUTER JOIN (Dependents d 
			INNER JOIN eeDependentRelation eeDR on eeDR.eeDependentRelationID =d.eeDependentRelationID) 
				on d.PersonsID = ppc.PersonsID and d.eeDependentRelationID in (2,4)
		Left outer JOIN PersonAdditionalInfo pai ON pai.PersonsID = ppc.PersonsID

Where 	(ppc.PersonsID = @intPersonID) and 
			ppc.eeElectionTypeID != 16 and
			isnull(ppc.FastAppStatusFlag,0) in (0,1) and
			pr.FastAppUsedFlag = 1 AND 
			pr.FastAppProductType in (1,2,3,4,5) and 
			ppc.CoverageEndDate is NULL and
			nypc.CoverageEndDate is NULL 
			 
		
	Order By ppc.eeElectionTypeID desc 
   
   
 END 

