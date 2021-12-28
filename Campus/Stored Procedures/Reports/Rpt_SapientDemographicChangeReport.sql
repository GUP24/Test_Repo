if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_SapientDemographicChangeReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_SapientDemographicChangeReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO




/**************************************************************************************************
FOR:		Rpt_SapientDemographicChangeReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[9/3/02] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Displays changes about basic demographic data for employee
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
10/23/2002	Jchospail	Changed for TTWEB #2854; The results were being selected according to change date of the old value. 
				modified the logic so that we select results based on the new value which is the actual change date.
10/25/2002	Jchospail	Special handling for NULL value comparison for field Adress2. NULL values in these fields was giving erroneous results
10/28/2002	Jchospail	Changed name from FirstName, LastName to LastName, FirstName to be consistenet with other reports
4/22/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_SapientDemographicChangeReport  
(@BeginDate DateTime, @EndDate DateTime, @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SET NOCOUNT ON

DECLARE 	@PersonsID int,
		@FirstName varchar(50),
		@LastName varchar(50),
		@Address varchar(50),
		@Address2 varchar(50),
		@City varchar(50),
		@State varchar(50),
		@Zip varchar(10),
		@EndDatePlusOne DateTime,
		@eeMaritalStatusID int

SET		@EndDatePlusOne = DATEADD(d,1,@EndDate)


CREATE TABLE #TEMPRESULT
		(PersonsID int,
		FirstNameOld varchar(50),
		LastNameOld varchar(50),
		AddressOld varchar(50),
		Address2Old varchar(50),
		CityOld varchar(50),
		StateOld varchar(50),
		ZipOld varchar(10),
		eeMaritalStatusIDOld int,
		FirstNameNew varchar(50),
		LastNameNew varchar(50),
		AddressNew varchar(50),
		Address2New varchar(50),
		CityNew varchar(50),
		StateNew varchar(50),
		ZipNew varchar(10),
		eeMaritalStatusIDNew int,
		HistoryDataChangeDate DateTime,
		UpdateNumber int,
		ActualChangeDate DateTime -- 10/23/2002
		)
	
CREATE TABLE #TEMP
		(PersonsID int,
		FirstNameOld varchar(50),
		LastNameOld varchar(50),
		AddressOld varchar(50),
		Address2Old varchar(50),
		CityOld varchar(50),
		StateOld varchar(50),
		ZipOld varchar(10),
		eeMaritalStatusIDOld int,
		FirstNameNew varchar(50),
		LastNameNew varchar(50),
		AddressNew varchar(50),
		Address2New varchar(50),
		CityNew varchar(50),
		StateNew varchar(50),
		ZipNew varchar(10),
		eeMaritalStatusIDNew int,
		HistoryDataChangeDate DateTime,
		UpdateNumber int,
		ActualChangeDate DateTime -- 10/23/2002
		)


DECLARE 	PersonFetch INSENSITIVE CURSOR FOR


SELECT	DISTINCT
		PersonsID,
		FirstName,
		LastName,
		Address,
		Address2,
		City,
		State,
		Zip,
		P.eeMaritalStatusID
FROM
		Persons P
		INNER JOIN eeMaritalStatus EM ON P.eeMaritalStatusID = EM.eeMaritalStatusID
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
WHERE
		EA.AdministrationID = @AdminID
		AND P.EmployersId = @EmployersID
		--AND P.DataChangeDate >= @BeginDate
		--AND (P.DataChangeDate <= @EndDatePlusOne  OR P.DataChangeDate IS NULL)
		AND EXISTS
			(
				SELECT	PersonsID
				FROM		PersonsHistory PH
				WHERE	PH.PersonsID = P.PersonsID
				AND 	(
						PH.FirstName <> P.FirstName
						OR PH.LastName <> P.LastName
						OR PH.Address <> P.Address
						OR ISNULL(PH.Address2,' ' ) <> ISNULL(P.Address2,' ')
						OR PH.City <> P.City
						OR PH.State <> P.State
						OR PH.Zip <> P.Zip
						OR PH.eeMaritalStatusID <> P.eeMaritalStatusID
					)	
			)



OPEN 		PersonFetch

FETCH 	NEXT 	FROM	PersonFetch	INTO
		@PersonsID ,
		@FirstName ,
		@LastName ,
		@Address ,
		@Address2 ,
		@City ,
		@State ,
		@Zip ,
		@eeMaritalStatusID  	

WHILE 	@@FETCH_STATUS = 0
		BEGIN
			BEGIN
				INSERT INTO	#TEMP
				SELECT 	PersonsID,
						FirstName,
						LastName,
						Address,
						Address2,
						City,
						State,
						Zip,
						eeMaritalStatusID,
						NULL,
						NULL,
						NULL,
						NULL,
						NULL,
						NULL,
						NULL,
						NULL,	
						HistoryDataChangeDate,
						UpdateNumber
				FROM
						PersonsHistory PH
				WHERE
						PH.PersonsID = @PersonsID
						--AND ( PH.HistoryDataChangeDate >= @BeginDate AND HistoryDataChangeDate <= @EndDatePlusOne)
				ORDER BY	
						PH.HistoryDataChangeDate DESC,
						UpdateNumber DESC								

				INSERT INTO	#TEMPRESULT
				SELECT TOP 1 	PersonsID,
						FirstNameOld ,
						LastNameOld ,
						AddressOld ,
						Address2Old ,
						CityOld ,
						StateOld ,
						ZipOld ,
						eeMaritalStatusIDOld ,
						FirstNameNew ,
						LastNameNew ,
						AddressNew ,
						Address2New ,
						CityNew ,
						StateNew ,
						ZipNew ,
						eeMaritalStatusIDNew, 
						HistoryDataChangeDate,
						UpdateNumber,
						NULL
				FROM				
						#TEMP
				WHERE
						PersonsID = @PersonsID
						AND 	(
								LastNameOld <> @LastName
								OR FirstNameOld <> @FirstName
								OR AddressOld <> @Address
								OR ISNULL(Address2Old,' ') <> ISNULL(@Address2,' ')
								OR StateOld <> @State
								OR CityOld <> @City
								OR ZipOld <> @Zip
								OR eeMaritalStatusIDOld <> @eeMaritalStatusID		
							)
		
				UPDATE	#TEMPRESULT
				SET		FirstNameNew = @FirstName,
						LastNameNew = @LastName,
						AddressNew  = @Address,
						Address2New = @Address2,
						StateNew = @State,
						CityNew = @City,
						ZipNew = @Zip,
						eeMaritalStatusIDNew = @eeMaritalStatusID,
						ActualChangeDate = (	
									SELECT TOP 1 HistoryDataChangeDate 
									FROM 		PersonsHistory 
									WHERE	
											DataChangeDate =  T1.HistoryDataChangeDate
											 AND PersonsID = @PersonsID 
								       ) -- 10/23/2002 This is the date when the modification was made. 
				FROM 		#TEMPRESULT T1

				WHERE	
						PersonsID = @PersonsID
	
			END
	

		FETCH 	NEXT 	FROM	PersonFetch	INTO
		@PersonsID ,
		@FirstName ,
		@LastName ,
		@Address ,
		@Address2 ,
		@City ,
		@State ,
		@Zip ,
		@eeMaritalStatusID  		

		END

CLOSE 		PersonFetch
DEALLOCATE 	PersonFetch

SET NOCOUNT OFF		


SELECT 	P.SSN,
		--FirstNameOld  + ', ' + LastNameOld AS [Old Name],
		LastNameOld  + ', ' + FirstNameOld AS [Old Name],
		AddressOld ,
		Address2Old ,
		CityOld ,
		StateOld ,
		ZipOld ,
		(SELECT MaritalStatusName FROM eeMaritalStatus WHERE eeMaritalStatusID = eeMaritalStatusIDOld)  AS MaritalStatusOld,
		(SELECT MaritalStatusName FROM eeMaritalStatus WHERE eeMaritalStatusID = eeMaritalStatusIDNew) As MaritalStatusNew,
		--FirstNameNew + ', ' +LastNameNew AS [New Name],
		LastNameNew + ', ' + FirstNameNew AS [New Name],
		AddressNew ,
		Address2New ,
		CityNew ,
		StateNew ,
		ZipNew ,
		CASE P.eeGenderID 
			WHEN '1' THEN 'M'
			WHEN '2' THEN 'F'
		END AS Gender,
		(CASE WHEN ((DATEPART(mm, P.DateOfBirth) > DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GetDate()) AS VarChar) AS DateTime)))) OR ((DATEPART(mm, P.DateOfBirth) = DATEPART(mm, CAST('1/1/' + CAST(DATEPART(yyyy, GetDate()) AS VarChar) AS DateTime))) AND (DATEPART(dd, P.DateOfBirth) > DATEPART(dd, CAST('1/1/' + CAST(DATEPART(yyyy, GetDate()) AS VarChar) AS DateTime))))
			THEN (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GetDate()) AS VarChar) AS DateTime) - 365) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
				ELSE (SELECT DATEDIFF(yyyy, Persons.DateOfBirth, CAST('1/1/' + CAST(DATEPART(yyyy, GetDate()) AS VarChar) AS DateTime)) FROM Persons WHERE Persons.PersonsID = P.PersonsID)
		END) AS Age ,
		ES.PersonStatusName,        
		O1.OrgFieldValue AS Office,
		Employers.Name AS EmployerName
		
FROM 		
		Persons P
		INNER JOIN #TEMPRESULT P1 ON P.PersonsID = P1.PersonsID
		INNER JOIN EmployerPersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID
			AND ES.EmployersID = P.EmployersID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
		LEFT JOIN PersonOrgValue PO ON PO.PersonsID = P.PersonsID
		LEFT JOIN OrgFieldsValues O1 ON O1.OrgFieldID = PO.OrgField1ID
WHERE	
		(DATEDIFF(DD,P1.ActualChangeDate,@BeginDate) < 0 OR DATEDIFF(DD,P1.ActualChangeDate,@BeginDate) = 0)
		AND  (DATEDIFF(DD,P1.ActualChangeDate,@EndDate) > 0 OR DATEDIFF(DD,P1.ActualChangeDate,@EndDate) = 0) -- 10/23/2002 show only if modified within the date range

DROP TABLE	#TEMP
DROP TABLE	#TEMPRESULT
			
		

















GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientDemographicChangeReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SapientDemographicChangeReport]  TO [Campus_Reports]
GO

