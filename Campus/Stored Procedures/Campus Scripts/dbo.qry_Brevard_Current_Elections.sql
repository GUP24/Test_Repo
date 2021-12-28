if exists (select * from sysobjects where id = object_id(N'[dbo].[qry_Brevard_Current_Elections]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[qry_Brevard_Current_Elections]
GO

CREATE PROCEDURE [dbo].[qry_Brevard_Current_Elections]  
( 

		@intEmployersID  	as int 
)  
  
AS  
  
/******************************************************************  
Purpose : 	This is a "Current Elections without Dependent" data 
			extract query that is run once a month.
  
Inputs  :     
    
Authors : Gopala         4/17/2007  
  
History: 
  
Notes:  exec qry_Brevard_Current_Elections   
*******************************************************************/  
  
set nocount on  
  
--Begin Test Data  
Declare @AdminID int , @EmployersID int, @GroupID int, @NextYear int, @ShowOptOut int  
--Select @AdminID = 87, @EmployersID = 24, @GroupID = 11, @NextYear = 1 , @ShowOptOut = 0 
--Select @AdminID = 87, @EmployersID = @intEmployersID, @GroupID = 11, @NextYear = 1 , @ShowOptOut = 0 
--Select @AdminID = 22292, @EmployersID = 43, @GroupID = 11, @NextYear = 1 , @ShowOptOut = 0 
Select @AdminID = 87, @EmployersID = @intEmployersID, @GroupID = 11, @NextYear = 1 , @ShowOptOut = 0 



--End Test Data  
  
DECLARE @cmd nvarchar(4000)  
DECLARE @selectPersons varchar(4000)  
DECLARE @from varchar(2000)  
DECLARE @where varchar(1000)  
DECLARE @PendingTable varchar(50)  
  
If @NextYear = 2  
 Set @PendingTable = 'NextYearPendingPersCoverage'  
Else  
 Set @PendingTable = 'PendingPersCoverage'  
  
  
CREATE TABLE #TEMP(  
   PersonsID int,  
   PersonFlag int,  
   EESSN varchar(11),  
   EELastName varchar(50),  
   EEFirstName varchar(50),  
   EEMiddleName varchar (15),  
   EEBirthDate datetime,  
   EEGender char,  
   EEAddress varchar(50),
   EEAddress2 varchar(50),
   EECity varchar(50),
   EEState varchar(2),  
   EEZip varchar(10),  
   EEHomePhone varchar(15),
   EEStatus varchar(50),  
   EELocation varchar(50),  
   EEClass varchar(50),  
   EEHireDate datetime,  
   EETerminationDate datetime,  
   EERetirementDate datetime,  
   DepSSN varchar(11),  
   DepLastName varchar(50),  
   DepFirstName varchar(50),  
   DepMiddleName varchar(15),  
   DepRelationship varchar(50),  
   DepStatus varchar(50),  
   DepBirthDate datetime,  
   DepGender char,  
   EEEffectiveDate datetime,  
   DepEffectiveDate datetime,  
   EEAssignmentDate datetime,  
   DepAssignmentDate datetime,  
   ProductName varchar(50),  
   OptionName varchar(255),  
   CoverageLevel varchar(50),  
   CoverageAmount dec(18, 2),  
   PendingAmount dec(18, 2),  
   GoalAmount dec(18, 2),  
   PayPeriodCost dec(18, 2),  
   MonthlyEECost dec(18, 2),  
   MonthlyERCost dec(18, 2),  
   MonthlyPremium dec(18, 2),  
   EventDate datetime,  
   EventName varchar(100),  
   Credits dec(18, 2),  
   OriginalVolume dec(18, 2),  
   VolumeAge int,  
   Salary1 dec(18, 2),  
   Salary2 dec(18, 2),  
   Salary3 dec(18, 2),  
   Salary4 dec(18, 2),  
   Salary5 dec(18, 2),  
   Salary6 dec(18, 2),  
   Salary7 dec(18, 2),  
   MLProdLevel1 varchar(50),  
   MLProdLevel2 varchar(50),  
   MLProdLevel3 varchar(50),  
   MLProdLevel4 varchar(50),  
   MLProdLevel5 varchar(50),  
   MLProdLevel6 varchar(50),  
   MLProdLevel7 varchar(50),  
   MLProdLevel8 varchar(50),  
   MLProdLevel9 varchar(50),  
   ProductType int,  
   PersonsCoverageID int)  
  
SET NOCOUNT ON  
  
-- This Insert/Select statement is used in both current year and next year for persons  
SET @selectPersons = '  
 INSERT INTO  #TEMP    
 SELECT P.PersonsID,  
  1,  
  P.SSN,  
  P.LastName,  
  P.FirstName,  
  P.MiddleName,  
  P.DateOfBirth,  
  CASE P.eeGenderID   
   WHEN ''1'' THEN ''M''  
   WHEN ''2'' THEN ''F''  
   ELSE ''U''  
  END AS Gender,  
  P.Address,
  P.Address2,
  P.City,
  P.State,  
  P.Zip,  
  P.HomePhone,
  EPS.PersonStatusName,  
  EL.Name,  
  EC.ClassName,  
  P.HireDate,  
  P.TerminationDate,  
  P.RetirementDate,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  PC.CoverageBeginDate,  
  NULL,  
  PC.AssignmentDate,  
  NULL,  
  PR.ProductName,  
  O.OptionName,  
  OC.CoverageName,  
  PC.Volume,  
  (   
   Select    TOP 1 (PP.Volume )  
   From   ' + ltrim(@PendingTable) + ' PP   
   Where   PP.PersonsCoverageID = PC.PersonsCoverageID  
   Order By   PP.DataChangeDate Desc   
  ) AS PendingVolume,  
  PC.GoalAmount,  
  PC.PayPeriodCostPre + PC.PayPeriodCostPost,  
  PC.MonthlyCostPre + PC.MonthlyCostPost,  
  PC.MonthlyPremium - (PC.MonthlyCostPre + PC.MonthlyCostPost),  
  PC.MonthlyPremium,  
  PC.EventDate,  
  CASE ' + ltrim(@NextYear) + '  
   WHEN 2 THEN ''Annual Enrollment'' 
   ELSE EE.EmployersEventName  
  END,  
  PC.Credits,  
  PC.OriginalVolume,  
  PC.VolumeAge,  
  PS.Salary1Value,  
  PS.Salary2Value,  
  PS.Salary3Value,  
  PS.Salary4Value,  
  PS.Salary5Value,  
  PS.Salary6Value,  
  PS.Salary7Value,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  NULL,  
  PR.EEProductTypeID,  
  PC.PersonsCoverageID'  
  
-- This where clause is used in each insert to #temp.    
SET @where = '  
 WHERE    
  P.EmployersID = ' + ltrim(@EmployersID) + '  
  AND (PC.CoverageEndDate >= GetDate() OR PC.CoverageEndDate IS NULL) '  
  
If @ShowOptOut = 0  
 SET @where = @where + ' and O.OptOutFlag = 0'  
  
IF @NextYear = 2 -- Process Next Year  
BEGIN  
 -- The generic From clause for next year.  Dependent insert appends extra tables to this from clause  
 SET @from = '  
  FROM    
   Persons  P  
   INNER JOIN NextYearPersonCoverage PC ON P.PersonsID = PC.PersonsID  
   INNER JOIN NextYearProducts PR ON PR.ProductsID = PC.ProductsID  
   INNER JOIN NextYearOptions O ON O.OptionsID = PC.OptionsID  
   INNER JOIN NextYearSalaries PS ON PS.PersonsID = P.PersonsID  
   INNER JOIN EmployersLocation EL ON EL.EmployersID = P.EmployersID  
    AND EL.EmployersLocationID = P.EmployersLocationID  
   INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID  
    AND EC.EmployersID = P.EmployersID  
   INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID  
    AND EE.EmployersID = PC.EmployersID  
   INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID  
    AND EPS.EmployersID = P.EmployersID  
   LEFT JOIN NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID  
    AND OC.OptionsID = O.OptionsID '   
  
 -- Get the multi level products only.  I do it this way to avoid a cursor.  
 SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID = 11' AS NVARCHAR(4000))  
 exec sp_executesql @cmd  
  
 -- Update the level names for the multi level products  
 UPDATE  t  
 SET MLPRODLEVEL1 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 1  
  
 UPDATE  t  
 SET MLPRODLEVEL2 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 2  
  
 UPDATE  t  
 SET MLPRODLEVEL3 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 3  
  
 UPDATE  t  
 SET MLPRODLEVEL4 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 4  
  
 UPDATE  t  
 SET MLPRODLEVEL5 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 5  
  
 UPDATE  t  
 SET MLPRODLEVEL6 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 6  
  
 UPDATE  t  
 SET MLPRODLEVEL7 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 7  
  
 UPDATE  t  
 SET MLPRODLEVEL8 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 8  
  
 UPDATE  t  
 SET MLPRODLEVEL9 = LevelName  
 FROM  #TEMP t  
  INNER JOIN NextYearPersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN NextYearOptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 9  
  
 -- Get the rest of the products  
 SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID != 11' AS NVARCHAR(4000))  
 exec sp_executesql @cmd  
  
END  
ELSE  
BEGIN -- Current Year   
 -- The generic from statement used in each insert  
 SET @from = '  
  FROM    
   Persons  P  
   INNER JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID  
   INNER JOIN Products PR ON PR.ProductsID = PC.ProductsID  
   INNER JOIN Options O ON O.OptionsID = PC.OptionsID  
   INNER JOIN PersonSalaryValue PS ON PS.PersonsID = P.PersonsID  
   INNER JOIN EmployersEvents EE ON EE.eeEventsID = PC.eeEventID  
    AND EE.EmployersID = PC.EmployersID  
   INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID  
   INNER JOIN Classes EC ON EC.eeClassID = P.eeClassID  
    AND EC.EmployersID = P.EmployersID  
   INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID  
    AND EPS.EmployersID = P.EmployersID  
   LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID  
    AND OC.OptionsID = O.OptionsID '  
  
 -- Insert all elections for person for multi level product  
 SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID = 11' AS NVARCHAR(4000))  
 EXEC sp_executesql @cmd  
  
 -- Set the level names for multi level products  
 UPDATE  t  
 SET MLPRODLEVEL1 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 1  
  
 UPDATE  t  
 SET MLPRODLEVEL2 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 2  
  
 UPDATE  t  
 SET MLPRODLEVEL3 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 3  
  
 UPDATE  t  
 SET MLPRODLEVEL4 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 4  
  
 UPDATE  t  
 SET MLPRODLEVEL5 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 5  
  
 UPDATE  t  
 SET MLPRODLEVEL6 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 6  
  
 UPDATE  t  
 SET MLPRODLEVEL7 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 7  
  
 UPDATE  t  
 SET MLPRODLEVEL8 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 8  
  
 UPDATE  t  
 SET MLPRODLEVEL9 = LevelName  
 FROM  #TEMP t  
  INNER JOIN PersonsLevelCoverage plc on t.personsCoverageID = plc.personsCoverageID  
  INNER JOIN OptionsLevels ol ON plc.OptionsLevelsID = ol.OptionsLevelsID  
   AND plc.LevelFlag = ol.LevelFlag  
 WHERE  ol.LevelFlag = 9  
  
 -- Insert the rest of the products for the person  
 SET @cmd = CAST(@selectPersons + @from + @where + ' AND PR.eeProductTypeID != 11' AS NVARCHAR(4000))  
 EXEC sp_executesql @cmd  
  
END  
     
SET NOCOUNT OFF  
  
-- Due to the large result set for NISD, we are limiting the results set to what Excel can handle on one sheet.  
If (Select count(*) from #TEMP) >= 100000 -- The Excel limit per worksheet  
 SELECT 'The number of rows of data that has been requested exceeds the permitted limit of 100,000 and therefore cannot be processed. Please contact your Client Manager for another alterative for obtaining the desired data.' AS Message  
ELSE  
 SELECT  DISTINCT EESSN AS [EE SSN],  
  EELASTNAME AS [LAST NAME],  
  EEFIRSTNAME AS [FIRST NAME],  
  EEMIDDLENAME AS [MIDDLE NAME],  
  Convert (varchar, EEBIRTHDATE, 101) AS [BIRTH DATE],  
  EEGENDER AS [GENDER],  
  EEAddress as [ADDRESS],
  EEaddress2 as [ADDRESS2],
  EECity as [CITY],
  EESTATE AS [STATE],  
  EEZIP AS [ZIP],  
  EEHomePhone as [HOME PHONE],
  EESTATUS AS [STATUS],  
  EELOCATION AS [LOCATION],  
  EECLASS AS [CLASS],  
  Convert (varchar, EEHIREDATE, 101) AS [HIRE DATE],  
  Convert (varchar, EETERMINATIONDATE, 101) AS [TERM DATE],  
  Convert (varchar, EERETIREMENTDATE, 101) AS [RETIRE DATE],  
  Convert (varchar, EEEFFECTIVEDATE, 101) AS [EE EFFECTIVE],  
  Convert (varchar, EEASSIGNMENTDATE, 101) AS [EE DATE ELECTED],  
  PRODUCTNAME AS [PRODUCT],  
  OPTIONNAME AS [OPTION],  
  COVERAGELEVEL AS [COVERAGE LEVEL],  
  COVERAGEAMOUNT AS [COVERAGE AMOUNT],  
  PENDINGAMOUNT AS [PENDING EOI AMOUNT],  
  GOALAMOUNT AS [GOAL AMOUNT],  
  PAYPERIODCOST AS [PAY PERIOD COST],  
  MONTHLYEECOST AS [MO. EE COST],  
  MONTHLYERCOST AS [MO. ER COST],  
  MONTHLYPREMIUM AS [MO. PREMIUM],  
  Convert (varchar, EVENTDATE, 101) AS [EVENT DATE],  
  EVENTNAME AS [EVENT NAME],  
  CREDITS AS [CREDITS],  
  ORIGINALVOLUME AS [ORG. VOLUME],  
  VOLUMEAGE AS [REDUCTION AGE],  
  SALARY1 AS [SALARY1],  
  SALARY2 AS [SALARY2],  
  SALARY3 AS [SALARY3],  
  SALARY4 AS [SALARY4],  
  SALARY5 AS [SALARY5],  
  SALARY6 AS [SALARY6],  
  SALARY7 AS [SALARY7],  
  MLPRODLEVEL1 AS [OPT LEVEL-1],  
  MLPRODLEVEL2 AS [OPT LEVEL-2],  
  MLPRODLEVEL3 AS [OPT LEVEL-3],  
  MLPRODLEVEL4 AS [OPT LEVEL-4],  
  MLPRODLEVEL5 AS [OPT LEVEL-5],  
  MLPRODLEVEL6 AS [OPT LEVEL-6],  
  MLPRODLEVEL7 AS [OPT LEVEL-7],  
  MLPRODLEVEL8 AS [OPT LEVEL-8],  
  MLPRODLEVEL9 AS [OPT LEVEL-9],  
  O1.orgfieldvalue as [ORG_FIELD1],   
  O2.orgfieldvalue as [ORG_FIELD2],   
  O3.orgfieldvalue as [ORG_FIELD3],   
  O4.orgfieldvalue as [ORG_FIELD4],   
  O5.orgfieldvalue as [ORG_FIELD5],   
  O6.orgfieldvalue as [ORG_FIELD6],   
  O7.orgfieldvalue as [ORG_FIELD7],   
  O8.orgfieldvalue as [ORG_FIELD8],   
  O9.orgfieldvalue as [ORG_FIELD9],   
  Pod.OrgDate1 as [ORG_DATE1],   
  Pod.OrgDate2 as [ORG_DATE2],   
  Pod.OrgDate3 as [ORG_DATE3],   
  Pod.OrgDate4 as [ORG_DATE4],   
  Pod.OrgDate5 as [ORG_DATE5]  
 FROM  #TEMP T  
 left outer join PersonOrgDateValue Pod on Pod.personsid = T.personsid  
 left outer join PersonOrgValue Pov on Pov.personsid = T.personsid  
 left outer join OrgFieldsValues O1 on O1.Orgfieldid = Pov.Orgfield1ID  
 left outer join OrgFieldsValues O2 on O2.Orgfieldid = Pov.Orgfield2ID  
 left outer join OrgFieldsValues O3 on O3.Orgfieldid = Pov.Orgfield3ID  
 left outer join OrgFieldsValues O4 on O4.Orgfieldid = Pov.Orgfield4ID  
 left outer join OrgFieldsValues O5 on O5.Orgfieldid = Pov.Orgfield5ID  
 left outer join OrgFieldsValues O6 on O6.Orgfieldid = Pov.Orgfield6ID  
 left outer join OrgFieldsValues O7 on O7.Orgfieldid = Pov.Orgfield7ID  
 left outer join OrgFieldsValues O8 on O8.Orgfieldid = Pov.Orgfield8ID  
 left outer join OrgFieldsValues O9 on O9.Orgfieldid = Pov.Orgfield9ID  
 ORDER BY  EESSN, EELastName,EEFirstName,EEMiddleName   
  
DROP TABLE #TEMP  
  
RETURN
GO

