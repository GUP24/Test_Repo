

-- OK for Campus 4.0 - PK
CREATE PROCEDURE [dbo].[sp_BR_Round]
(
@AnnualSalary1 decimal(18,5), @RoundScale1 decimal(18,5), @RoundDirection varchar(50)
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
********************************************************************************/

Set nocount on

Declare @AnnualSalary Decimal(18,5)
Declare @RoundScale decimal(18,5)
Declare @RoundedAnnualSalary Decimal(18,5)
DECLARE @RoundedAnnualSalary1 decimal(18,5) 

--Select '@AnnualSalary1', @AnnualSalary1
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




go
dba.stagetodbo
go
