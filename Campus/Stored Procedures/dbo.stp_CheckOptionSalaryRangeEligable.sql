
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CheckOptionSalaryRangeEligable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CheckOptionSalaryRangeEligable]
GO
/***********************************************************************************
Author : 	Simon Shortman
Date :		07/01/2002
DESCRIPTION	Check for Salary eligibility for Option based on Person. This store
		procedure works for current year and next year
MODIFICATION HISTORY
01/09/2003	Pradeep		Add Encryption Logic
06/26/2003  kbeke       Changed type of @Salary to decimal(10,2) - ttweb 4666 - decimal place
        was being dropped during convert to nvarchar
***********************************************************************************/

create procedure [dbo].[stp_CheckOptionSalaryRangeEligable] (
    @EmployersID    as int,
    @PersonsID      as int,
    @ProductsID     as int,
    @OptionsID      as int,
    @ThisYear       as bit = 1,
    @IsEligable     as bit output
) 

WITH ENCRYPTION
AS
    
SET NOCOUNT ON

    declare @SalaryEligibilityFlag	        as tinyint
    declare @SalaryMinCheckFlag	                as tinyint
    declare @SalaryEligibilityMinAmount	        as float
    declare @SalaryEligibilityMinProcessFlag	as tinyint
    declare @SalaryMaxCheckFlag	                as tinyint
    declare @SalaryEligibilityMaxAmount	        as float
    declare @SalaryEligibilityMaxProcessFlag	as tinyint
    declare @SalaryTypeID                       as int
    declare @Salary                             as decimal(10,2)    -- 6/26/03 KB

    declare @MaxConditionMet                    as bit
    declare @MinConditionMet                    as bit
    declare @Operator                           as nvarchar(2)
    declare @query                              as nvarchar(255)
    declare @paramdef                           as nvarchar(255)

    set @IsEligable = 0

    if @ThisYear = 1
    begin
        select
            @SalaryEligibilityFlag           = SalaryEligibilityFlag,
            @SalaryMinCheckFlag              = SalaryMinCheckFlag,
            @SalaryEligibilityMinAmount      = SalaryEligibilityMinAmount,
            @SalaryEligibilityMinProcessFlag = SalaryEligibilityMinProcessFlag,
            @SalaryMaxCheckFlag              = SalaryMaxCheckFlag,
            @SalaryEligibilityMaxAmount      = SalaryEligibilityMaxAmount,
            @SalaryEligibilityMaxProcessFlag = SalaryEligibilityMaxProcessFlag
        from
            Options
        where
            EmployersID   = @EmployersID and
            ProductsID    = @ProductsID and
            OptionsID     = @OptionsID
    end
    else -- ****** CONDITION SHOULD BE PRESENT , CHECK FOR NEXT YEAR VALUE AND PUT IT HERE. *****
    begin
        select
            @SalaryEligibilityFlag           = SalaryEligibilityFlag,
            @SalaryMinCheckFlag              = SalaryMinCheckFlag,
            @SalaryEligibilityMinAmount      = SalaryEligibilityMinAmount,
            @SalaryEligibilityMinProcessFlag = SalaryEligibilityMinProcessFlag,
            @SalaryMaxCheckFlag              = SalaryMaxCheckFlag,
            @SalaryEligibilityMaxAmount      = SalaryEligibilityMaxAmount,
            @SalaryEligibilityMaxProcessFlag = SalaryEligibilityMaxProcessFlag
        from
            NextYearOptions
        where
            EmployersID   = @EmployersID and
            ProductsID    = @ProductsID and
            OptionsID     = @OptionsID
    end

    if @SalaryEligibilityFlag = 0
    begin
        set @IsEligable = 1        
    end
    else
    begin

        if @ThisYear = 1
        begin
            select
                @Salary = 
                case Products.SalaryTypesID
                    when 1 then PersonSalaryValue.Salary1Value
                    when 2 then PersonSalaryValue.Salary2Value
                    when 3 then PersonSalaryValue.Salary3Value
                    when 4 then PersonSalaryValue.Salary4Value
                    when 5 then PersonSalaryValue.Salary5Value
                    when 6 then PersonSalaryValue.Salary6Value
                    when 7 then PersonSalaryValue.Salary7Value
                end 
            from 
                PersonSalaryValue, 
                Products
            where
                Products.ProductsID            = @ProductsID and
                Products.EmployersID           = @EmployersID and
                PersonSalaryValue.PersonsID    = @PersonsID and
                PersonSalaryValue.EmployersID  = @EmployersID
        end
        else
        begin
            select
                @Salary = 
                case NextYearProducts.SalaryTypesID
                    when 1 then NextYearSalaries.Salary1Value
                    when 2 then NextYearSalaries.Salary2Value
                    when 3 then NextYearSalaries.Salary3Value
                    when 4 then NextYearSalaries.Salary4Value
                    when 5 then NextYearSalaries.Salary5Value
                    when 6 then NextYearSalaries.Salary6Value
                    when 7 then NextYearSalaries.Salary7Value
                end 
            from 
                NextYearSalaries, 
                NextYearProducts
            where
                NextYearProducts.ProductsID  = @ProductsID and
                NextYearProducts.EmployersID = @EmployersID and
                NextYearSalaries.PersonsID   = @PersonsID
        end            

        if @SalaryMinCheckFlag = 1 
        begin
	    select @Operator = 
                (case @SalaryEligibilityMinProcessFlag
         	    when 1 then '<' 
                    when 2 then '>' 
                    when 3 then '>=' 
                    when 4 then '<='
		    when 5 then '=' 
                    when 6 then '<>' 
                end)

            set @MinConditionMet = 0

            set @query = N''+'if ' + convert(nvarchar(10),@Salary) + ' ' + @Operator + ' ' + convert(nvarchar(10),@SalaryEligibilityMinAmount) + char(13) + ' set @MinConditionMet = 1'
            set @paramdef = N''+'@MinConditionMet bit OUTPUT '
            exec sp_executesql @query, @paramdef, @MinConditionMet output
        end


        if @SalaryMaxCheckFlag = 1 
        begin
	    select @Operator = 
                (case @SalaryEligibilityMaxProcessFlag
         	    when 1 then '<' 
                    when 2 then '>' 
                    when 3 then '>=' 
                    when 4 then '<='
		    when 5 then '=' 
                    when 6 then '<>' 
                end)

            set @MaxConditionMet = 0

            set @query = N''+'if ' + convert(nvarchar(10),@Salary) + ' ' + @Operator + ' ' + convert(nvarchar(10),@SalaryEligibilityMaxAmount) + char(13) + ' set @MaxConditionMet = 1'
            set @paramdef = N''+'@MaxConditionMet bit OUTPUT '
            exec sp_executesql @query, @paramdef, @MaxConditionMet output
        end

        if @SalaryMinCheckFlag = 1 and @SalaryMaxCheckFlag = 1
        begin
            if @MinConditionMet = 1 and @MaxConditionMet = 1
                set @IsEligable = 1
        end

        if @SalaryMinCheckFlag = 1 and @SalaryMaxCheckFlag = 0
        begin
            if @MinConditionMet = 1
                set @IsEligable = 1
        end        

        if @SalaryMinCheckFlag = 0 and @SalaryMaxCheckFlag = 1
        begin
            if @MaxConditionMet = 1
                set @IsEligable = 1
        end        

        if @SalaryMinCheckFlag = 0 and @SalaryMaxCheckFlag = 0
        begin
            set @IsEligable = 1
        end        
    end

GO

grant  execute  on [dbo].[stp_CheckOptionSalaryRangeEligable] TO [eeCampus]
GO

