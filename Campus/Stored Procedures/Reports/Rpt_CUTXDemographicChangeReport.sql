if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_CUTXDemographicChangeReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_CUTXDemographicChangeReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Rpt_CUTXDemographicChangeReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[9/18/02] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Displays changes about basic demographic data for employee
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
10/23/2002	Jchospail	Changed for TTWEB #2854	The results were being selected according to change date of the old value . 
				modified the logic so that we select results based on the new value which is the actual change date.
10/25/2002	Jchospail	Special handling for NULL value comparison for fields HomePhone and Adress2. NULL values in these fields was giving erroneous results . 
4/23/2003	sdarisipudi	Changed to V5.0
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_CUTXDemographicChangeReport 
(@BeginDate DateTime, @EndDate DateTime, @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

DECLARE 	@PersonsID int,
		@HomePhone varchar(20),
		@Address varchar(50),
		@Address2 varchar(50),
		@City varchar(50),
		@State varchar(50),
		@Zip varchar(10),
		@EndDatePlusOne DateTime,
		@eeMaritalStatusID int

SET		@EndDatePlusOne = DATEADD(d,1,@EndDate)

SET NOCOUNT ON

CREATE TABLE #TEMPRESULT
		(PersonsID int,
		HomePhoneOld varchar(20),	
		AddressOld varchar(50),
		Address2Old varchar(50),
		CityOld varchar(50),
		StateOld varchar(50),
		ZipOld varchar(10),
		eeMaritalStatusIDOld int,
		HomePhoneNew varchar(20),	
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
		HomePhoneOld varchar(20),	
		AddressOld varchar(50),
		Address2Old varchar(50),
		CityOld varchar(50),
		StateOld varchar(50),
		ZipOld varchar(10),
		eeMaritalStatusIDOld int,
		HomePhoneNew varchar(20),	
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
		HomePhone,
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
		AND EXISTS
			(
				SELECT	PersonsID
				FROM		PersonsHistory PH
				WHERE	PH.PersonsID = P.PersonsID
				AND 	(
						ISNULL(PH.HomePhone,' ') <> ISNULL(P.HomePhone,' ')
						OR PH.Address <> P.Address
						OR ISNULL(PH.Address2,' ') <> ISNULL(P.Address2,' ')
						OR PH.City <> P.City
						OR PH.State <> P.State
						OR PH.Zip <> P.Zip
						OR PH.eeMaritalStatusID <> P.eeMaritalStatusID
					)	
			)



OPEN 		PersonFetch

FETCH 	NEXT 	FROM	PersonFetch	INTO
		@PersonsID ,
		@HomePhone,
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
						HomePhone,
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
						HistoryDataChangeDate,
						UpdateNumber,
						NULL
				FROM
						PersonsHistory PH
				WHERE
						PH.PersonsID = @PersonsID
						--AND ( PH.HistoryDataChangeDate >= @BeginDate AND HistoryDataChangeDate <= @EndDatePlusOne) -- 10/23/2002
				ORDER BY	
						PH.HistoryDataChangeDate DESC,
						UpdateNumber DESC								

				INSERT INTO	#TEMPRESULT
				SELECT TOP 1 	PersonsID,
						HomePhoneOld,
						AddressOld ,
						Address2Old ,
						CityOld ,
						StateOld ,
						ZipOld ,
						eeMaritalStatusIDOld ,
						HomePhoneNew,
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
								ISNULL(HomePhoneOld,' ') <> ISNULL(@HomePhone,' ')
								OR AddressOld <> @Address
								OR ISNULL(Address2Old,' ') <> ISNULL(@Address2,' ')
								OR StateOld <> @State
								OR CityOld <> @City
								OR ZipOld <> @Zip
								OR eeMaritalStatusIDOld <> @eeMaritalStatusID		
							)
		
				UPDATE	#TEMPRESULT
				SET		HomePhoneNew = @HomePhone,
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
		@HomePhone,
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
		P.LastName + ', ' + P.FirstName AS [Employee Name],
		HomePhoneOld AS [Old Phone No],
		AddressOld ,
		Address2Old ,
		CityOld ,
		StateOld ,
		ZipOld ,
		(SELECT MaritalStatusName FROM eeMaritalStatus WHERE eeMaritalStatusID = eeMaritalStatusIDOld)  AS MaritalStatusOld,
		(SELECT MaritalStatusName FROM eeMaritalStatus WHERE eeMaritalStatusID = eeMaritalStatusIDNew) As MaritalStatusNew,
		HomePhoneNew AS [New Phone No],
		AddressNew ,
		Address2New ,
		CityNew ,
		StateNew ,
		ZipNew ,
		ES.PersonStatusName,        
		Employers.Name AS EmployerName,
		--P.DataChangeDate
		P1.ActualChangeDate AS DataChangeDate -- 10/23/2002
		
FROM 		
		Persons P
		INNER JOIN #TEMPRESULT P1 ON P.PersonsID = P1.PersonsID
		INNER JOIN EmployerPersonStatus ES ON ES.eePersonStatusID = P.eePersonStatusID
			AND ES.EmployersID = P.EmployersID
		INNER JOIN Employers ON Employers.EmployersID = P.EmployersID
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

GRANT  EXECUTE  ON [dbo].[Rpt_CUTXDemographicChangeReport]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_CUTXDemographicChangeReport]  TO [Campus_Reports]
GO

