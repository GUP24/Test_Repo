/****** Object:  Stored Procedure dbo.Rpt_EDView    Script Date: 8/26/2005 5:39:09 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_EDView]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_EDView]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.Rpt_EDView    Script Date: 8/26/2005 5:39:09 PM ******/



CREATE PROCEDURE  [dbo].[Rpt_EDView] 
	(
		@EmployersID 	int,
		@PersonsID		int,
		@RptNumber		int,
		@Detailed		tinyint = 1
	) 
									
AS

 
/***************************************************************************************************************
Name:  			Rpt_EDView 

Purpose: 	
 		
History:
08/23/2004		Nathan Johnson		Created

11/01/2004		Nathan Johnson		Added Rejected Coverage, and cleaned up queries.

01/03/2006		Richard W. Collins	Rewrote queries for NY Coverage History to look for NY Product & option name if
									available otherwise to use CY Product & option name.
***************************************************************************************************************/

SET NOCOUNT ON
 
DECLARE	@intError	int
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

--DECLARE @PersonsID 	int
--select @PersonsID = PersonsID from Persons where SSN = @SSN

IF @Detailed = 1 
BEGIN
	--1 - Person's Record
	IF @RptNumber = 1
	BEGIN
		select P.*, '|||', POV.*, '|||', POD.*, '|||', POS.*, '|||', PIV.* 
		from Persons P  
		LEFT OUTER JOIN PersonOrgValue POV ON P.PersonsID = POV.PersonsID    
		LEFT OUTER JOIN PersonOrgDateValue POD ON P.PersonsID = POD.PersonsID
		LEFT OUTER JOIN PersonSalaryValue POS ON P.PersonsID = POS.PersonsID 
		LEFT OUTER JOIN PersonInfoValue PIV ON P.PersonsID = PIV.PersonsID
		where P.PersonsID = @PersonsID 
		order by P.datachangedate desc  
		GOTO EXITBLOCK
	END
		
	--2 - Org Field Records
	IF @RptNumber = 2
	BEGIN
		select CAST('(' + O1.EmployerKey + ') ' + CAST(OrgField1ID as varchar) as varchar) as OrgField1, 
		CAST('(' + O2.EmployerKey + ') ' + CAST(OrgField2ID as varchar) as varchar) as OrgField2, 
		CAST('(' + O3.EmployerKey + ') ' + CAST(OrgField3ID as varchar) as varchar) as OrgField3, 
		CAST('(' + O4.EmployerKey + ') ' + CAST(OrgField4ID as varchar) as varchar) as OrgField4, 
		CAST('(' + O5.EmployerKey + ') ' + CAST(OrgField5ID as varchar) as varchar) as OrgField5, 
		CAST('(' + O6.EmployerKey + ') ' + CAST(OrgField6ID as varchar) as varchar) as OrgField6, 
		CAST('(' + O7.EmployerKey + ') ' + CAST(OrgField7ID as varchar) as varchar) as OrgField7, 
		CAST('(' + O8.EmployerKey + ') ' + CAST(OrgField8ID as varchar) as varchar) as OrgField8, 
		CAST('(' + O9.EmployerKey + ') ' + CAST(OrgField9ID as varchar) as varchar) as OrgField9, 
		POV.DataChangeDate  
		from   PersonOrgValue POV
		JOIN Persons P ON POV.PersonsID = P.PersonsID
		LEFT JOIN OrgFieldsValues O1 ON POV.OrgField1ID = O1.OrgFieldID
		LEFT JOIN OrgFieldsValues O2 ON POV.OrgField2ID = O2.OrgFieldID
		LEFT JOIN OrgFieldsValues O3 ON POV.OrgField3ID = O3.OrgFieldID
		LEFT JOIN OrgFieldsValues O4 ON POV.OrgField4ID = O4.OrgFieldID
		LEFT JOIN OrgFieldsValues O5 ON POV.OrgField5ID = O5.OrgFieldID
		LEFT JOIN OrgFieldsValues O6 ON POV.OrgField6ID = O6.OrgFieldID
		LEFT JOIN OrgFieldsValues O7 ON POV.OrgField7ID = O7.OrgFieldID
		LEFT JOIN OrgFieldsValues O8 ON POV.OrgField8ID = O8.OrgFieldID
		LEFT JOIN OrgFieldsValues O9 ON POV.OrgField9ID = O9.OrgFieldID  
		where P.PersonsID = @PersonsID 
		order by POV.datachangedate desc   
		GOTO EXITBLOCK
	END
		
	--3 - Person's History Records
	IF @RptNumber = 3
	BEGIN
		SELECT PH.* FROM PersonsHistory PH
		WHERE PH.PersonsID = @PersonsID   
		order by PH.historydatachangedate desc, PH.updatenumber desc
		GOTO EXITBLOCK
	END
		
	--4 - Persons Org Field HISTORY Records
	IF @RptNumber = 4
	BEGIN
		SELECT POV.* FROM PersonOrgValueHistory POV 
		WHERE POV.PersonsID = @PersonsID   
		order by POV.historydatachangedate desc, POV.updatenumber desc    
		GOTO EXITBLOCK
	END
		
	--5 - Persons Org Date HISTORY Record
	IF @RptNumber = 5
	BEGIN
		select POD.* from PersonOrgDateValueHistory POD  
		WHERE POD.PersonsID = @PersonsID   
		order by POD.historydatachangedate desc, POD.updatenumber desc    
		GOTO EXITBLOCK
	END
		
	--6 - Persons Salary HISTORY Record
	IF @RptNumber = 6
	BEGIN
		select POS.* from PersonSalaryValueHistory POS   
		WHERE POS.PersonsID = @PersonsID   
		order by POS.historydatachangedate desc, POS.updatenumber desc    
		GOTO EXITBLOCK
	END
		
	--7 - Persons Info Value HISTORY Record
	IF @RptNumber = 7
	BEGIN
		select PIV.* from PersonInfoValueHistory PIV
		WHERE PIV.PersonsID = @PersonsID   
		order by PIV.historydatachangedate desc, PIV.updatenumber desc    
		GOTO EXITBLOCK
	END
		
	--8 - Persons Dependent COBRA Coverage Record
	IF @RptNumber = 8
	BEGIN
		SELECT Z.* FROM PersonDependentCobraCoverage Z
		WHERE Z.PersonsID = @PersonsID  
		order by Z.ProductsID, Z.datachangedate desc 
		GOTO EXITBLOCK
	END
		
	--9 - Persons Dependent COBRA Coverage HISTORY Record
	IF @RptNumber = 9
	BEGIN
		SELECT Z.* FROM PersonDependentCobraCoverageHistory Z  
		WHERE Z.PersonsID = @PersonsID   
		order by ProductsID, Historydatachangedate desc, UpdateNumber DESC  
		GOTO EXITBLOCK
	END
		
	--10 - Consolidated Persons Coverage Record
	IF @RptNumber = 10
	BEGIN
		select PersonsCoverageID,
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,    
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,   
		z.* from consolidatedpercoverage z  
		where z.PersonsID = @PersonsID    
		order by z.productname, z.datachangedate desc 
		GOTO EXITBLOCK
	END
		
	--11 - APP-Persons Coverage Record
	IF @RptNumber = 11
	BEGIN
		 select PersonsCoverageID,  
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName, 
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* from appPersonCoverage z   
		where z.personsid = @PersonsID 
		order by z.productname, z.datachangedate desc   
		GOTO EXITBLOCK
	END
		
	--12 - APP-Persons HISTORY Coverage Record
	IF @RptNumber = 12
	BEGIN
		select PersonsCoverageID,
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,    
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,   
		z.* from appPersonCoverageHistory z   
		where z.personsid = @PersonsID    
		order by z.productname, z.historydatachangedate desc, updatenumber desc  
		GOTO EXITBLOCK
	END
		
	--13 - PENDING -Persons Coverage Record
	IF @RptNumber = 13
	BEGIN
		select PersonsCoverageID,
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,    
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,   
		z.* from PendingPersCoverage z    
		where z.personsid = @PersonsID    
		order by z.productname, z.datachangedate desc 
		GOTO EXITBLOCK
	END
		
	--14 - PENDING -Persons HISTORY Coverage Record
	IF @RptNumber = 14
	BEGIN
		select PersonsCoverageID,
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,    
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,   
		z.* from PendingPersCoverageHistory z 
		where z.personsid = @PersonsID    
		order by z.productname, z.historydatachangedate desc, z.updatenumber desc
		GOTO EXITBLOCK
	END
		
	--15 - Persons Coverage Record
	IF @RptNumber = 15
	BEGIN
		select PersonsCoverageID,
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,    
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,   
		z.* from PersonCoverage z
		where z.personsid = @PersonsID    
		order by z.productname, z.datachangedate desc 
		GOTO EXITBLOCK
	END
		
	--16 - Persons Coverage HISTORY Record
	IF @RptNumber = 16
	BEGIN
		select PersonsCoverageID,
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,    
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,   
		z.* from PersonCoverageHistory z  
		where z.personsid = @PersonsID    
		order by z.productname, z.historydatachangedate desc, z.updatenumber desc
		GOTO EXITBLOCK
	END
		
	--17 - NEXT YEAR Persons Coverage Record
	IF @RptNumber = 17
	BEGIN
		select PersonsCoverageID, 
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,  
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* from NextYearPersonCoverage z  
		where z.personsid = @PersonsID 
		order by z.productname, z.datachangedate desc   
		GOTO EXITBLOCK
	END
		
	--18 - NEXT YEAR Persons Coverage Record History
	IF @RptNumber = 18
	BEGIN
		SELECT 
			PersonsCoverageID,  
			CASE ISNULL(NYP.ProductName,'') WHEN '' THEN '(' + ISNULL(p.employerKey,'NULL') + ') ' + P.ProductName
													ELSE '(' + ISNULL(NYP.employerKey,'NULL') + ') ' + NYP.ProductName END as ProductName,
			CASE ISNULL(NYO.OptionName,'') WHEN '' 	THEN '(' + ISNULL(p.employerKey,'NULL') + ') ' + O.OptionName 
													ELSE '(' + ISNULL(NYO.employerKey,'NULL') + ') ' +	NYO.OptionName END as OptionName,
			z.* 
		FROM NextYearPersonCoverageHistory z 
			JOIN Persons Per on Z.PersonsID = Per.PersonsID  
			LEFT OUTER JOIN NextYearProducts NYP 	on z.[productsID]	=	NYP.[ProductsID]
			LEFT OUTER JOIN Products p 				on z.[ProductsID] 	= 	P.[ProductsID]
			LEFT OUTER JOIN NextYearOptions NYO 	on z.[OptionsID] 	= 	NYO.[OptionsID]
			LEFT OUTER JOIN Options o 				on z.[OptionsID] 	= 	O.[OptionsID]
		WHERE PER.[Personsid] 	= @PersonsID  
		AND   PER.[EmployersID] = @EmployersID
		ORDER BY z.ProductName, z.historydatachangedate desc

		GOTO EXITBLOCK
	END
		
	--19 - NEXT YEAR Salaries
	IF @RptNumber = 19
	BEGIN
		select z.* from NextYearSalaries z  
		where z.personsid = @PersonsID 
		order by z.datachangedate desc 
		GOTO EXITBLOCK
	END
		
	--20 - NEXT YEAR Salaries Record History
	IF @RptNumber = 20
	BEGIN
		select z.* from NextYearSalariesHistory z  
		where z.personsid = @PersonsID
		order by z.historydatachangedate desc 
		GOTO EXITBLOCK
	END
		
	--21 - NEXT YEAR PENDING Persons Coverage Record
	IF @RptNumber = 21
	BEGIN
		select PersonsCoverageID,  
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName,  
		z.* from NextYearPendingPersCoverage z   
		where z.personsid = @PersonsID  
		order by z.productname, z.datachangedate desc    
		GOTO EXITBLOCK
	END
		
	--22 - NEXT YEAR PENDING HISTORY Coverage Record
	IF @RptNumber = 22
	BEGIN
	
		SELECT 
			PersonsCoverageID,  
			CASE ISNULL(NYP.ProductName,'') WHEN '' THEN '(' + ISNULL(p.employerKey,'NULL') + ') ' + P.ProductName
													ELSE '(' + ISNULL(NYP.employerKey,'NULL') + ') ' + NYP.ProductName END as ProductName,
			CASE ISNULL(NYO.OptionName,'') WHEN '' 	THEN '(' + ISNULL(p.employerKey,'NULL') + ') ' + O.OptionName 
													ELSE '(' + ISNULL(NYO.employerKey,'NULL') + ') ' +	NYO.OptionName END as OptionName,
			z.* 
		FROM NextYearPendingPersCoverageHistory z 
			JOIN Persons Per on Z.PersonsID = Per.PersonsID  
			LEFT OUTER JOIN NextYearProducts NYP 	on z.[productsID]	=	NYP.[ProductsID]
			LEFT OUTER JOIN Products p 				on z.[ProductsID] 	= 	P.[ProductsID]
			LEFT OUTER JOIN NextYearOptions NYO 	on z.[OptionsID] 	= 	NYO.[OptionsID]
			LEFT OUTER JOIN Options o 				on z.[OptionsID] 	= 	O.[OptionsID]
		WHERE PER.[Personsid] 	= @PersonsID  
		AND   PER.[EmployersID] = @EmployersID
		ORDER BY z.ProductName, z.historydatachangedate desc
		/*
		select PersonsCoverageID,  
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,  
		z.* from NextYearPendingPersCoverageHistory z
		where z.personsid = @PersonsID
		order by z.productname, z.historydatachangedate desc
		*/
		GOTO EXITBLOCK
	END
		
	--23 - Dependents Record
	IF @RptNumber = 23
	BEGIN
		SELECT D.* from Dependents D 
		where D.PersonsID = @PersonsID  
		order by d.DependentsID, d.DataChangeDate DESC   
		GOTO EXITBLOCK
	END
		
	--24 - Dependents HISTORY Record
	IF @RptNumber = 24
	BEGIN
		SELECT D.* from DependentsHistory D  
		where D.PersonsID = @PersonsID  
		order by d.DependentsID, d.HistoryDataChangeDate DESC
		GOTO EXITBLOCK
	END
		
	--25 - Consolidated-Dependents Coverage Record
	IF @RptNumber = 25
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,   
		z.* from ConsolidatedDepcoverage Z 
		inner join Dependents A ON A.DependentsID = Z.DependentsID
		JOIN Persons P on a.PersonsID = P.PersonsID
		where p.PersonsID = @PersonsID
		order by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc   
		GOTO EXITBLOCK
	END
		
	--26 - App-Dependents Coverage Record
	IF @RptNumber = 26
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,    
		Z.* from AppDependentCoverage Z
		inner join Dependents A ON A.DependentsID = Z.DependentsID
		JOIN Persons P on a.PersonsID = P.PersonsID
		where p.PersonsId = @PersonsID
		order by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc
		GOTO EXITBLOCK
	END
		
	--27 - App-Dependents HISTORY Coverage Record
	IF @RptNumber = 27
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,    
		Z.* from AppDependentCoverageHistory Z
		inner join Dependents A ON A.DependentsID = Z.DependentsID
		JOIN Persons P on a.PersonsID = P.PersonsID
		where p.PersonsId = @PersonsID
		order by Z.PersonsCoverageID, z.DependentsID, Z.historydatachangedate desc
		GOTO EXITBLOCK
	END
		
	--28 - Dependents Coverage Record
	IF @RptNumber = 28
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,   
		z.* from DependentCoverage Z
		inner join Dependents A ON A.DependentsID = Z.DependentsID
		JOIN Persons P on a.PersonsID = P.PersonsID
		where p.PersonsID = @PersonsID
		order by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc
		GOTO EXITBLOCK
	END
		
	--29 - Dependents Coverage HISTORY Record
	IF @RptNumber = 29
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,   
		z.* from DependentCoverageHistory Z
		inner join Dependents A ON A.DependentsID = Z.DependentsID
		JOIN Persons P on a.PersonsID = P.PersonsID
		where p.PersonsID = @PersonsID
		order by Z.PersonsCoverageID, z.DependentsID, Z.historydatachangedate desc
		GOTO EXITBLOCK
	END
		
	--30 - NEXT YEAR Dependents Coverage Record
	IF @RptNumber = 30
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,  
		z.* from NextYearDependentCoverage Z
		inner join Dependents A ON A.DependentsID = Z.DependentsID
		JOIN Persons P on a.PersonsID = P.PersonsID
		where p.PersonsID = @PersonsID
		order by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc
		GOTO EXITBLOCK
	END
		
	--31 - NEXT YEAR Dependents Coverage HISTORY Record
	IF @RptNumber = 31
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,  
		z.* from NextYearDependentCoverageHistory Z
		inner join Dependents A ON A.DependentsID = Z.DependentsID
		JOIN Persons P on a.PersonsID = P.PersonsID
		where p.PersonsID = @PersonsID
		order by Z.PersonsCoverageID, z.DependentsID, Z.historydatachangedate desc
		GOTO EXITBLOCK
	END


	--34 - Rejected AppPersonCoverage
	IF @RptNumber = 34
	BEGIN
		select PersonsCoverageID,                                                                                         
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,       
		z.* from RejectedAppPersonCoverage z                                                                                         
		where z.personsid = @PersonsID                                                                             
		order by z.productname, z.datachangedate desc        
		GOTO EXITBLOCK
	END

	--35 - Rejected AppPersonCoverage HISTORY
	IF @RptNumber = 35
	BEGIN
		select PersonsCoverageID,                                                                                         
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,       
		z.* from RejectedAppPersonCoverageHistory z                                                                                         
		where z.personsid = @PersonsID                                                                             
		order by z.productname, z.historydatachangedate desc        
		GOTO EXITBLOCK
	END

	--36 - Rejected PendingPersCoverage
	IF @RptNumber = 36
	BEGIN
		select PersonsCoverageID,                                                                                         
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,       
		z.* from RejectedPendingPersCoverage z                                                                                         
		where z.personsid = @PersonsID                                                                             
		order by z.productname, z.datachangedate desc        
		GOTO EXITBLOCK
	END

	--37 - Rejected PendingPersCoverage HISTORY
	IF @RptNumber = 37
	BEGIN
		select PersonsCoverageID,                                                                                         
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,       
		z.* from RejectedPendingPersCoverageHistory z                                                                                         
		where z.personsid = @PersonsID                                                                             
		order by z.productname, z.historydatachangedate desc        
		GOTO EXITBLOCK
	END

	--38 - Rejected AppDependentCoverage
	IF @RptNumber = 38
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,   
		Z.* from RejectedAppDependentCoverage Z                                                                        
		inner join Dependents A ON A.DependentsID = Z.DependentsID                                             
		JOIN Persons P on a.PersonsID = P.PersonsID                                                            
		where p.PersonsId = @PersonsID                                                                  
		order by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc         
		GOTO EXITBLOCK
	END

	--39 - Rejected AppDependentCoverage HISTORY
	IF @RptNumber = 39
	BEGIN
		select (Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName,   
		Z.* from RejectedAppDependentCoverageHistory Z                                                                        
		inner join Dependents A ON A.DependentsID = Z.DependentsID                                             
		JOIN Persons P on a.PersonsID = P.PersonsID                                                            
		where p.PersonsId = @PersonsID                                                                  
		order by Z.PersonsCoverageID, z.DependentsID, Z.Historydatachangedate desc          
		GOTO EXITBLOCK
	END


	--40 - Rejected NYPendingPersCoverage
	IF @RptNumber = 40
	BEGIN
		select PersonsCoverageID,                                                                                         
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,       
		z.* from RejectedNYPendingPersCoverage z                                                                                         
		where z.personsid = @PersonsID                                                                             
		order by z.productname, z.datachangedate desc        
		GOTO EXITBLOCK
	END

	--41 - Rejected NYPendingPersCoverage HISTORY
	IF @RptNumber = 41
	BEGIN
		SELECT 
			PersonsCoverageID,  
			CASE ISNULL(NYP.ProductName,'') WHEN '' THEN '(' + ISNULL(p.employerKey,'NULL') + ') ' + P.ProductName
													ELSE '(' + ISNULL(NYP.employerKey,'NULL') + ') ' + NYP.ProductName END as ProductName,
			CASE ISNULL(NYO.OptionName,'') WHEN '' 	THEN '(' + ISNULL(p.employerKey,'NULL') + ') ' + O.OptionName 
													ELSE '(' + ISNULL(NYO.employerKey,'NULL') + ') ' +	NYO.OptionName END as OptionName,
			z.* 
		FROM RejectedNYPendingPersCoverageHistory z 
			JOIN Persons Per on Z.PersonsID = Per.PersonsID  
			LEFT OUTER JOIN NextYearProducts NYP 	on z.[productsID]	=	NYP.[ProductsID]
			LEFT OUTER JOIN Products p 				on z.[ProductsID] 	= 	P.[ProductsID]
			LEFT OUTER JOIN NextYearOptions NYO 	on z.[OptionsID] 	= 	NYO.[OptionsID]
			LEFT OUTER JOIN Options o 				on z.[OptionsID] 	= 	O.[OptionsID]
		WHERE PER.[Personsid] 	= @PersonsID  
		AND   PER.[EmployersID] = @EmployersID
		ORDER BY z.ProductName, z.historydatachangedate desc

/*	
		select PersonsCoverageID,                                                                                         
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,   
		(Select '(' + IsNull(EmployerKey, 'NULL') + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName,       
		z.* from RejectedNYPendingPersCoverageHistory z                                                                                         
		where z.personsid = @PersonsID                                                                             
		order by z.productname, z.historydatachangedate desc        
*/		
		GOTO EXITBLOCK
	END


END




EXITBLOCK:


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'There was an Error.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN




GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

