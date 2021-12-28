if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapRound]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapRound]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS OFF 
GO

CREATE FUNCTION [dbo].[mapRound] (@AnnualSalary1 decimal(18, 5), @RoundScale1 decimal(18, 5), @RoundDirection varchar(50))  

RETURNS decimal(18, 5)

BEGIN 
	Declare @AnnualSalary Decimal(18,5)
	Declare @RoundScale decimal(18,5)
	Declare @RoundedAnnualSalary Decimal(18,5)
	DECLARE @RoundedAnnualSalary1 decimal(18,5) 

	if @AnnualSalary1 is not null
		Begin
			Set @AnnualSalary = convert(Decimal(18,5), @AnnualSalary1)
			Set @RoundScale = Convert(Decimal(18,5), @RoundScale1)
		End
	if @RoundDirection = 'UP'
		begin
			select @RoundedAnnualSalary = round(@AnnualSalary+((@RoundScale/100)*49), -log10(@RoundScale))
		end
	else
		if @RoundDirection = 'DOWN'
			begin
				select @RoundedAnnualSalary = round ( @AnnualSalary-(@RoundScale/2), -log10(@RoundScale))
			end
		else
			if @RoundDirection = 'NEAREST'
				begin
					select @RoundedAnnualSalary = round ( @AnnualSalary, -log10(@RoundScale))
				end
			else
				if @RoundDirection = 'EMPLOYERNEAREST'
						begin
							if @AnnualSalary >= 0.0 
								begin
									select @RoundedAnnualSalary = round ( @AnnualSalary, -log10(@RoundScale))
								end
							else
								begin--down
									select @RoundedAnnualSalary = round ( @AnnualSalary-(@RoundScale/2), -log10(@RoundScale))
								end
						end
				else
						if @RoundDirection = 'DO Nothing'
							begin
								select @RoundedAnnualSalary = round ( @AnnualSalary, -log10(@RoundScale))
							end

	Set @RoundedAnnualSalary1 = convert( decimal(18,5), @RoundedAnnualSalary)


	RETURN @RoundedAnnualSalary1
END



GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

