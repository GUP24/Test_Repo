if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_SapientChangedTransactions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_SapientChangedTransactions]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Sapient Changed Transactions
CAMPUS VERSION:	4.5 
DATE CREATED:	[7/24/02] 
AUTHOR: 	[]
DESCRIPTION:	Displays changes/transactions in plans made by employees in the entered period
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/30/2002	JChospail	For ttweb #2417
10/23/2002	JChospail	Changed for TTWEB #2854; The results were being selected according to 
				change date of the old value . modified the logic so that we select results 
				based on the new value which is the actual change date.
10/28/2002	JChospail	Added Effective date and Transaction Date for ttweb #2896 and incorporated NULL handling while comparing fields.
11/5/2002	Jchospail	Removed the criteria that checks that whether the coverage is effective within the specified period as per spec version 1.4
12/4/2002	Jchospail	Added logic to check whether Coverage end date has changed as per spec version 1.6
4/12/2003	sdarisipudi	Modified for Ver5.0 
7/21/2005	Carlis Knight	Modified for effiency for CE 10 deployment
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_SapientChangedTransactions 
	@BeginDate DateTime, 
	@EndDate DateTime , 
	@AdminID int , 
	@EmployersID int, 
	@GroupID int

AS

-- Begin Test Data
-- declare @BeginDate DateTime, @EndDate DateTime , @AdminID int , @EmployersID int
-- select @BeginDate ='1/1/2005', @EndDate = '2/1/2005' , @AdminID = 73 , @EmployersID = 18
-- End Test Data

DECLARE  
		@PersonCoverageID int,
		@ProductsID int, 
		@LevelFlag int, 
		@OptionsID int, 
		@LevelsID int,
		@Volume float,
		@PayPeriodCost float,
		@EndDatePlusOne DateTime,
		@CoverageEndDate DateTime, -- 12/4/2002
		@intRecordPosition int,
		@intRecordCount int

SET 	@EndDatePlusOne = DateAdd(d, 1, @EndDate)
SET	@intRecordPosition = 1

SET NOCOUNT ON

DECLARE @tblLoop Table(
	ProcessOrder int identity(1,1),
	PersonsCoverageID int, 
	OptionsID int,
	eeCoverageLevelsID int,
	Volume decimal(18,2),
	CoverageEndDate smalldatetime,
	PayPeriodCost decimal(18,2),
	LevelFlag int)


DECLARE @tblResult Table
		(PersonscoverageID int,
		OptionsIDOld int,
		OptionsIDNew int,
		eeCoverageLevelsIDOld int, 
		eeCoverageLevelsIDNew int,
		VolumeOld float, 
		VolumeNew float, 
		PayPeriodCostOld float,
		PayPeriodCostNew float,
		HistoryDataChangeDate datetime,
		UpdateNumber int,
		ActualChangeDate DateTime, -- 10/23/2002
		CoverageEndDateOld DateTime, -- 12/4/2002
		CoverageEndDateNew DateTime -- 12/4/2002
		)


DECLARE @tblTemp Table
		(PersonscoverageID int,
		OptionsIDOld int,
		OptionsIDNew int, 
		eeCoverageLevelsIDOld int,
		eeCoverageLevelsIDNew int, 
		VolumeOld float, 
		VolumeNew float, 
		PayPeriodCostOld float,
		PayPeriodCostNew float,
		HistoryDataChangeDate datetime,
		UpdateNumber int,
		ActualChangeDate DateTime, -- 10/23/2002,
		CoverageEndDateOld DateTime, -- 12/4/2002
		CoverageEndDateNew DateTime -- 12/4/2002
		)


INSERT	INTO @tblLoop (PersonsCoverageID,OptionsID,eeCoverageLevelsID,Volume,CoverageEndDate,
	PayPeriodCost,LevelFlag)
SELECT 	DISTINCT 
	PersonCoverage.PersonsCoverageID, 
	PersonCoverage.OptionsID,
	PersonCoverage.eeCoverageLevelsID,
	PersonCoverage.Volume,
	PersonCoverage.CoverageEndDate,
	CASE 	WHEN PersonCoverage.TaxFlag = '1' THEN PersonCoverage.PayPeriodCostPre 
		ELSE  PersonCoverage.PayPeriodCostPost 
	END,
	CASE 	WHEN PersonCoverage.CoverageChangeDate <> PersonCoverage.CoverageBeginDate THEN '1' 
		ELSE '0'
	END
FROM 	PersonCoverage 
	INNER JOIN Persons ON Persons.PersonsID = PersonCoverage.PersonsID
	INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = Persons.EmployersLocationID
	INNER JOIN PersoncoverageHistory PCH ON Personcoverage.PersonsCoverageID = PCH.PersonsCoverageID
	INNER JOIN PersoncoverageHistory PH ON PCH.PersonsCoverageID = PH.PersonsCoverageID
WHERE 	EA.AdministrationID = @AdminID
	AND 	(PCH.OptionsID != PersonCoverage.OptionsID 
			OR ISNULL(PCH.eeCoverageLevelsID,0) != ISNULL(PersonCoverage.eeCoverageLevelsID,0) 
			OR ISNULL(PCH.Volume,0) != ISNULL(PersonCoverage.Volume,0) 
			OR ISNULL(PCH.CoverageEndDate,'1/1/1900') != ISNULL(PersonCoverage.CoverageEndDate,'1/1/1900')
			OR (	(CASE 
					WHEN PersonCoverage.TaxFlag = '1' THEN ISNULL(PersonCoverage.PayPeriodCostPre,0) 
					ELSE  ISNULL(PersonCoverage.PayPeriodCostPost,0) 
				END) !=
			  	(CASE 
					WHEN PCH.TaxFlag = '1' THEN ISNULL(PCH.PayPeriodCostPre,0) 
					ELSE  ISNULL(PCH.PayPeriodCostPost,0) 
				END)
			   )
	    	) 
	AND PH.DataChangeDate = PCH.HistoryDataChangeDate
	AND PH.PersonsID = PCH.PersonsID
	AND PH.PersonsCoverageID = PCH.PersonsCoverageID
	AND DATEDIFF(DD,PH.HistoryDataChangeDate,@BeginDate) <=0 
	AND DATEDIFF(DD,PH.HistoryDataChangeDate,@EndDate) >=0 
	AND PersonCoverage.EmployersID = @EmployersID
							
SELECT @intRecordCount = count(*) FROM @tblLoop

WHILE @intRecordPosition <= @intRecordCount
	BEGIN		
		SELECT	@PersonCoverageID = PersonsCoverageID,
			@OptionsID = OptionsID,
			@LevelsID = eeCoverageLevelsID,
			@Volume = Volume,
			@CoverageEndDate = CoverageEndDate,
			@PayPeriodCost = PayPeriodCost,
			@LevelFlag = LevelFlag
		FROM	@tblLoop
		WHERE	ProcessOrder = @intRecordPosition
		
		INSERT INTO 	@tblTemp
		SELECT	PersonsCoverageID,
				OptionsID,
				NULL,
				eeCoverageLevelsID,
				NULL,
				Volume,
				NULL,
				CASE PC.TaxFlag 
					WHEN '1' THEN PayPeriodCostPre
					ELSE PayPeriodCostPost
				END,
				NULL,
				HistoryDataChangeDate,
				UpdateNumber,
				NULL,
				CoverageEndDate,
				NULL
		FROM 		
				PersoncoverageHistory PC
		WHERE 
				PersonsCoverageID = @PersonCoverageID
				--AND( HistoryDataChangeDate  >=  @BeginDate AND HistoryDataChangeDate <= @EndDatePlusOne) -- 10/30/2002
		ORDER BY 	HistoryDataChangeDate DESC,UpdateNumber Desc
		
		INSERT INTO 	@tblResult 
		SELECT TOP 1 	 PersonscoverageID,
				OptionsIDOld ,
				OptionsIDNew , 
				eeCoverageLevelsIDOld ,
				eeCoverageLevelsIDNew , 
				VolumeOld, 
				VolumeNew,
				PayPeriodCostOld,
				PayPeriodCostNew,
				HistoryDataChangeDate ,
				UpdateNumber,
				NULL,
				CoverageEndDateOld, -- 12/4/2002
				CoverageEndDateNew -- 12/4/2002

		FROM 
				@tblTemp			
		WHERE 
				PersonsCoverageID = @PersonCoverageID
				AND (OptionsIDOld <> @OptionsID OR ISNULL(eeCoverageLevelsIDOld,0) <> ISNULL(@LevelsID,0) OR ISNULL(VolumeOld,0) <> ISNULL(@Volume,0)
				OR ISNULL(PayPeriodCostOld,0) <> ISNULL(@PayPeriodCost,0) OR ISNULL(@CoverageEndDate,'1/1/1900') <> ISNULL(CoverageEndDateOld,'1/1/1900'))
		
		UPDATE 	@tblResult
		SET 		OptionsIDNew = @OptionsID,
		        		eeCoverageLevelsIDNew = @LevelsID,	
			        	VolumeNew = @Volume,
				PayPeriodCostNew = @PayPeriodCost,
				CoverageEndDateNew = @CoverageEndDate,	
				ActualChangeDate = (	
								SELECT TOP 1 HistoryDataChangeDate 
								FROM 		PersonCoverageHistory 
								WHERE	
										DataChangeDate =  T1.HistoryDataChangeDate
										 AND PersonsCoverageID = @PersonCoverageID 
							       ) -- 10/23/2002 This is the date when the modification was made. 
		FROM 		@tblResult T1
		WHERE 
				PersonsCoverageID = @PersonCoverageID
		
		
		SET @intRecordPosition = @intRecordPosition + 1
	END

SELECT 
	PC.PersonsCoverageID,
	Persons.LastName,
	Persons.FirstName,
	Persons.Address,
	Persons.Address2,
	Persons.City,
	Persons.State,
	Persons.Zip,
	Persons.SSN,
	CASE Persons.eeGenderID 
			WHEN '1' THEN 'M'

			WHEN '2' THEN 'F'
			WHEN '0' THEN 'Unknown'
	END AS Gender,
	(Select Options.OptionName From Options Where OptionsID = tR.OptionsIDOld) As OldOption,
	(Select Options.OptionName From Options Where OptionsID = tR.OptionsIDNew) As NewOption,
	(Select OptionsCoverageLevels.CoverageName From OptionsCoverageLevels Where OptionsCoverageLevels.eeCoverageLevelsID = tR.eeCoverageLevelsIDOld AND OptionsCoverageLevels.OptionsID = tR.OptionsIDOld) As OldTier,
	(Select OptionsCoverageLevels.CoverageName From OptionsCoverageLevels Where OptionsCoverageLevels.eeCoverageLevelsID = tR.eeCoverageLevelsIDNew AND OptionsCoverageLevels.OptionsID = tR.OptionsIDNew) AS NewTier,
	tR.VolumeOld ,
	tR.VolumeNew ,
	tR.PayPeriodCostOld ,
	tR.PayPeriodCostNew ,
	O2.OrgFieldValue AS PSID,
	O1.OrgFieldValue AS Office,
	(Select Employers.Name From Employers Where Employers.EmployersID = Persons.EmployersID) AS Employername,
	tR.ActualChangeDate,
	PC.CoverageChangeDate AS [Effective Date] ,-- 10/28/2002
	tR.CoverageEndDateOld, -- 12/4/2002
	tR.CoverageEndDateNew -- 12/4/2002

FROM 
	Persons INNER JOIN PersonCoverage PC ON Persons.PersonsID = PC.PersonsID
	INNER JOIN @tblResult tR ON tR.PersonsCoverageID = PC.PersonsCoverageID
	INNER JOIN Products ON Products.ProductsID = PC.ProductsID
	INNER JOIN Options ON Options.OptionsId = PC.OptionsID
	INNER JOIN eeGender ON eeGender.eeGenderID = Persons.eeGenderID	
	LEFT JOIN PersonOrgValue PO ON PO.PersonsID = Persons.PersonsID	
	LEFT JOIN OrgfieldsValues O2 ON O2.OrgfieldID = PO.OrgField2ID
	LEFT JOIN OrgfieldsValues O1 ON O1.OrgfieldID = PO.OrgField1ID
	LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC.eeCoverageLevelsID
	AND OC.OptionsID = Options.OptionsID

WHERE	
	(DATEDIFF(DD, tR.ActualChangeDate,@BeginDate) < 0 OR DATEDIFF(DD, tR.ActualChangeDate,@BeginDate) = 0)
	AND  (DATEDIFF(DD, tR.ActualChangeDate,@EndDate) > 0 OR DATEDIFF(DD, tR.ActualChangeDate,@EndDate) = 0) -- 10/23/2002 show only if modified within the date range
		


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

