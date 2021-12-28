

CREATE PROCEDURE stage.[stp_GetHSAEffectiveDate]
@intPersonID INT, 
@intEmployersID INT, 
@intProductsID INT,	
@intEventID	INT, 
@datEventDate	DATETIME, 
@intPositionID TINYINT, 
@OptEffDate DATETIME = NULL, 
@datEffDate Smalldatetime OUTPUT

AS

/******************************************************************************************
PROCEDURE NAME:	stp_GetHSAEffectiveDate
AUTHOR:		Subhash Darisipudi
DATE CREATED: 5/7/2009
DESCRIPTION: HSA Effective date: NH gets 1st of the mon following Med eff date/Hire Date; 
			Old hires having previous HSA terminated coverage will receive a day after the 
			previous coverage end date/Hire Date.
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
*******************************************************************************************/
/*
@intPositionID = 1 - NY; 0,2 - CY
*/

Declare @dtHDCBD smalldatetime, @IsNewHire int

exec stp_IsNewHire @intPersonID, @IsNewHire output

If @intPositionID <> 1 -- CY Eff Dt
	BEGIN
		If (@intEventID = 29 and @OptEffDate is not NULL) -- Current benefit By Manager
			set @datEffDate = @OptEffDate
		Else if @IsNewHire = 1
			Begin
				select Top 1 @dtHDCBD = CoverageChangeDate
				From AppPersonCoverage apc 
					Inner Join DependencyProducts dp on apc.ProductsID = dp.DependencyProductID
					Inner Join Options o on dp.DependencyOptionsID = o.OptionsID
				Where apc.PersonsID = @intPersonID
						and dp.PrimaryProductID = @intProductsID
						and o.HighdeductibleFlag = 1
				Order by apc.Datachangedate desc

				If @dtHDCBD is NULL
					select Top 1 @dtHDCBD = CoverageChangeDate
					From PersonCoverage pc 
						Inner Join DependencyProducts dp on pc.ProductsID = dp.DependencyProductID
						Inner Join Options o on dp.DependencyOptionsID = o.OptionsID
					Where pc.PersonsID = @intPersonID
							and dp.PrimaryProductID = @intProductsID
							and o.HighdeductibleFlag = 1
					Order by pc.Datachangedate desc

				If @dtHDCBD is NULL
					set @dtHDCBD = @datEventDate
				Else
					Begin
						If Day(@dtHDCBD) = 1
							set @datEffDate = @dtHDCBD
						Else
							Begin
								If Month(@dtHDCBD) < 12
									set @datEffDate = cast(Month(@dtHDCBD) + 1 as varchar(2)) + '/1/' + cast(Year(@dtHDCBD) as varchar(4))
								Else
									set @datEffDate = '1/1/' + cast(Year(@dtHDCBD) + 1 as varchar(4))
							End
					End
			End
		Else
			Begin
				select @datEffDate = dateadd(day,1,coverageenddate) 
				from personcoverage
				Where personsID = @intPersonID
					and ProductsID = @intProductsID

				If @datEffDate is NULL
					select top 1 @datEffDate = dateadd(day,1,coverageenddate) 
					from apppersoncoverage
					Where personsID = @intPersonID
						and ProductsID = @intProductsID
						and eeapprovalflagid = 1
						and coverageenddate is not null
					order by coverageenddate desc

				If @datEffDate is NULL
					set @datEffDate = @datEventDate
			End
	END
Else if @intPositionID = 1 -- NY Eff Dt
	BEGIN
		select Top 1 @dtHDCBD = CoverageChangeDate
		From NextYearPersonCoverage pc 
			Inner Join NextYearDependencyProducts dp on pc.ProductsID = dp.DependencyProductID
			Inner Join NextYearOptions o on dp.DependencyOptionsID = o.OptionsID
		Where pc.PersonsID = @intPersonID
				and dp.PrimaryProductID = @intProductsID
				and o.HighdeductibleFlag = 1
		Order by pc.datachangedate desc

		If @dtHDCBD is NULL
			select @datEffDate = ProductPlanStartDate
			From NextYearProducts
			Where ProductsID = @intProductsID
		Else
			Begin
				If Day(@dtHDCBD) = 1
					set @datEffDate = @dtHDCBD
				Else
					Begin
						If Month(@dtHDCBD) < 12
							set @datEffDate = cast(Month(@dtHDCBD) + 1 as varchar(2)) + '/1/' + cast(Year(@dtHDCBD) as varchar(4))
						Else
							set @datEffDate = '1/1/' + cast(Year(@dtHDCBD) + 1 as varchar(4))
					End
			End
		
	END
	
SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO