if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_Round]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_Round]
GO

SET QUOTED_IDENTIFIER ON
SET ANSI_NULLS ON
GO

-- OK for Campus 4.0 - PK
CREATE PROCEDURE dbo.stp_Round
(
@AnnualSalary1 decimal(18,5), @RoundScale1 decimal(18,5), @RoundDirection varchar(50), @RoundedAnnualSalary1 decimal(18,5) output
)

AS

/********************************************************************************
FOR:		Round
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
07/29/03	sch		modified rounding to not automatically offset
				by .01 for the UP and DOWN directions, adjusted the UP
				algorithm to round up once 1% of the scale has been reached
05/03/2004	yogesh	added roudning up 5000 to the processing logic.				
06/16/2004	yogesh	added rounding up 500 logic to the processing
05/02/2005	Steven  added rules for 6.6.  Now should work for any scale except a scale > 1 and < 10
********************************************************************************/

Set nocount on
declare @AnnualSalary decimal(18,5)
declare @RoundScale decimal(18,5)
declare @RoundedAnnualSalary decimal(18,5)
declare @RoundingPosition decimal(18, 5)
declare @PositionValue decimal(18, 5)
declare @CheckDivider varchar(50)
declare @temp varchar(50)

--Select '@AnnualSalary1', @AnnualSalary1
if @AnnualSalary1 is not null
	Begin
		Set @AnnualSalary = convert(Decimal(18,5), @AnnualSalary1)
		Set @RoundScale = Convert(Decimal(18,5), @RoundScale1)
		set @RoundingPosition = -log10(@RoundScale)
	End

if @RoundDirection = 'UP'
	begin
		set @RoundedAnnualSalary = ceiling(convert(decimal(18, 4), @AnnualSalary1) / @RoundScale) * @RoundScale 
	end
else if @RoundDirection = 'DOWN'
	begin
		set @RoundedAnnualSalary = floor(convert(decimal(18, 4), @AnnualSalary1) / @RoundScale) * @RoundScale 
	end
else
	begin
		if @RoundingPosition <= -1
		begin
			set @CheckDivider = substring(convert(varchar(20), @RoundScale), 1, charindex('.', convert(varchar(20), @RoundScale)) - 1) / 2
			set @PositionValue = substring(convert(varchar(20), @AnnualSalary), charindex('.', convert(varchar(20), @AnnualSalary)) - len(@CheckDivider), len(@CheckDivider))

			if @RoundingPosition <= -2
				begin
					if (cast(@AnnualSalary as int) % cast(@RoundScale as int)) < @CheckDivider
						set @RoundedAnnualSalary = floor(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
					else
						set @RoundedAnnualSalary = ceiling(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
				end
			else
				begin
					if @PositionValue >= @CheckDivider and @PositionValue < (@CheckDivider * 2)
						set @RoundedAnnualSalary = ceiling(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
					else if @PositionValue >= (@CheckDivider * 2) and @positionValue < (@CheckDivider * 3)
						set @RoundedAnnualSalary = floor(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
					else if @PositionValue < @CheckDivider
						set @RoundedAnnualSalary = floor(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
					else if @PositionValue >= (@CheckDivider * 3)
						set @RoundedAnnualSalary = ceiling(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
				end
		end
		else
		begin
			select @PositionValue = substring(convert(varchar(20), @AnnualSalary), charindex('.', convert(varchar(20), @AnnualSalary)) + convert(int, @RoundingPosition) + 1, 1)
			if @PositionValue < 5
				set @RoundedAnnualSalary = floor(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
			else if @PositionValue >= 5
				set @RoundedAnnualSalary = ceiling(convert(decimal(18, 5), @AnnualSalary) / @RoundScale) * @RoundScale
		end
	end
Set @RoundedAnnualSalary1 = convert(decimal(18, 5), @RoundedAnnualSalary)

GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO
