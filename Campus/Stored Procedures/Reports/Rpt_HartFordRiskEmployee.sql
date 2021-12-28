if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_HartFordRiskEmployee]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_HartFordRiskEmployee]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		HartFord Risk Employee
CAMPUS VERSION:	1 .1
DATE CREATED:	[7/9/02] 
AUTHOR: 	[Author]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
7/12/2002	Jchospail	version 4.5;
4/11/2003	sdarisipudi	Modified for Ver5.0; Product Employer Keys modified from 2/3 to 13/14 
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_HartFordRiskEmployee  
@rundate  smalldatetime,  @AdminID int , @EmployersID int, @GroupID int 
WITH ENCRYPTION
as

DECLARE	@Prod1Vol float
DECLARE	@Prod2Vol float
DECLARE	@Prod1BeginDate SmallDateTime
DECLARE	@Prod2BeginDate SmallDateTime
DECLARE	@PersonsID int
DECLARE	@EmployerName varchar(100)

SET NOCOUNT ON

SELECT 	@EmployerName = Name 
FROM 	Employers 
WHERE	EmployersID = @EmployersID 

CREATE TABLE #Tmp 
		(PersonsID int, 
		SSN Varchar(12),  
		LastName varchar(50) , 
		FirstName varChar(50) ,
		Gender varChar(50), 
		DateOfBirth smallDatetime, 
		CoreVol float(8), 
		CoreBegin smallDateTime, 
		SuppVol float(8), 
		SuppBegin smalldatetime, 
		TotalVol float(8), 
		EmployerName varchar(100) )

--Select * into #PerCov1 from PersonCoverage where 0 =1

CREATE TABLE #PerCov1
		(PersonscoverageID int, 
		PersonsID int, 
		CoverageChangeDate smalldatetime, 
		CoverageEndDate smalldatetime,
		Volume float,
		ProductsID int)

DELETE	
FROM		#PerCov1

INSERT INTO 	#PerCov1  
SELECT 	PersonscoverageID,
	 	PersonsID,
	 	CoverageChangeDate,
	 	CoverageEndDate,
	 	volume ,
   	 	ProductsID
FROM 		PersonCoverage 
WHERE  	employersID = @EmployersID 
		and ProductsID in (SELECT ProductsID FROM Products Where Products.EmployerKey IN (13,14))  --jchospail added on 5/2/2002  employer key works on all servers
		and personsid in (select personsid from persons where employerslocationID in ( select employerslocationid from EmpLocationAdmin where administrationID = @AdminID)) 
		and CoverageChangeDate <= @rundate
		and (CoverageEndDate is null or CoverageEndDate >= @Rundate) --jchospail 4/30/02

SELECT 	* 
INTO 		#TmpConsolidated1 
FROM 		AppPersonCoverage
WHERE 	employersID = @EmployersID 
		and ProductsID in (SELECT ProductsID FROM Products Where Products.EmployerKey IN (13,14))  --jchospail added on 5/2/2002
		and eeApprovalFlagID = 1 
		and CoverageChangeDate <= @rundate
		and (CoverageEndDate is null or CoverageEndDate >= @Rundate )--jchospail 4/30/02
		and personsid in (select personsid from persons where employerslocationID in ( select employerslocationid from EmpLocationAdmin where administrationID = @AdminID)) 
--Select * from #TmpConsolidated order By PersonsCoverageID 

DELETE FROM	#PerCov1 
WHERE	PersonsCoverageID in (Select PersonsCoverageID from #TmpConsolidated1)

INSERT INTO 	#PerCov1	
SELECT	PersonsCoverageID, 
		PersonsID, 
		CoverageChangeDate ,
		CoverageEndDate ,
		Volume,
		ProductsID
FROM		#TmpConsolidated1

DECLARE 	HartFord_1 CURSOR FOR
 
SELECT DISTINCT
		PersonsID 
FROM		#PerCov1

OPEN		 HartFord_1

FETCH NEXT FROM	
		HartFord_1 INTO @PersonsID

WHILE	 @@Fetch_status = 0
	BEGIN
		SET @Prod1Vol = 0
		SET @Prod2Vol = 0
		
		SELECT 	@Prod1Vol = Volume, 
				@Prod1BeginDate = CoverageChangeDate 
		FROM		#PerCov1 
		WHERE	ProductsID IN(Select ProductsID From Products Where Employerkey in (13))  and Personsid = @PersonsID --jchospail 5/2/2002 

		SELECT	@Prod2Vol = Volume, 
				@Prod2BeginDate = CoverageChangeDate 
		FROM		#PerCov1 
		WHERE	ProductsID IN(Select ProductsID From Products Where Employerkey in (14))  and Personsid = @PersonsID --jchospail 5/2/2002 	
		
		IF @Prod1Vol +@Prod2Vol > 500000
			INSERT INTO	#Tmp 
					(PersonsID, SSN, 
					LastName, 
					FirstName, 
					Gender, 
					DateOfBirth, 
					CoreVol, 
					CoreBegin, 
					SuppVol, 
					SuppBegin, 
					TotalVol, 
					EmployerName)

			SELECT 	Persons.PersonsID, 
					Persons.SSN, 
					Persons.lastName, 
					Persons.FirstName, 
					eeGender.GenderName, 
					Persons.DateOfBirth, 
					@Prod1Vol, 
					@Prod1Begindate, 
					@Prod2Vol, 
					@Prod2Begindate, 
					@Prod1Vol + @Prod2Vol, 
					@EmployerName
			FROM		Persons, eeGender 
			WHERE	Persons.eeGenderID = eeGender.eeGenderID 
					and Persons.PersonsID = @PersonsID

		FETCH NEXT FROM	
		HartFord_1 INTO @PersonsID

	END

CLOSE 		HartFord_1
DEALLOCATE 	HartFord_1

SELECT	PersonsID,SSN,  
		LastName, 
		FirstName, 
		Gender, 
		DateOfBirth, 
		CoreVol, 
		CoreBegin, 
		SuppVol, 
		SuppBegin, 
		TotalVol, 
		EmployerName 
FROM		#Tmp


DROP TABLE	#tmp
DROP TABLE 	#percov1
DROP TABLE	#TmpConsolidated1
















GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_HartFordRiskEmployee]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_HartFordRiskEmployee]  TO [Campus_Reports]
GO
