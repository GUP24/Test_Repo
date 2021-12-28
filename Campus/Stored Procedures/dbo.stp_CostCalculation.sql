
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CostCalculation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CostCalculation]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/********************************************************************************
FOR:		for Cost Calculation based on Formula
CAMPUS VERSION: 4.5
DATE CREATED:	01/01/2000
AUTHOR: 	Pradeep kumar
DESCRIPTION:	Will return the formulavalues id form Cost calculation based on person, 
		option and other Formula key element. this function is for current year. 
		If no combination is matching it will return formaula values ID = 0.	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
12/12/2002	Pradeep		Added the logic for product type 11.
07/16/2004	yogesh		Changed the code to handle it more efficiently
5/19/2005	yogesh		there is a problem when "State" is a part of the key. The quotes are missing. 
						I am putting quotes around key value as it is defined as varchar in the database.
********************************************************************************/
CREATE procedure dbo.stp_CostCalculation
(
    @ProductsID int, 
    @Optionsid int, 
    @eeCoverageLevelsID int, 
    @PersonsID int, 
    @Employersid int, 
    @FormulaValuesID int output,
    @LevelString varchar(100) = '' 	
)

as


/**	TEST CODE
declare   @ProductsID int, 
    @Optionsid int, 
    @eeCoverageLevelsID int, 
    @PersonsID int, 
    @Employersid int, 
    @FormulaValuesID int ,
    @LevelString varchar(100)


select @ProductsID  = 688, 
    @Optionsid  = 2163, 
    @eeCoverageLevelsID  = 0, 
    @PersonsID  = 111701, 
    @Employersid  = 24, 
    @LevelString  = '3:9:10' 	

**/

declare @parmdef nvarchar(4000)
declare @KeycombinationID int
declare @eeTablekeysid int
declare @keyvalue varchar(10)
declare @strg nvarchar(4000)
declare @reccnt int
declare @columnName varchar(50)
declare @cmd nvarchar(4000)
declare @KeyCount int
declare @columnvalue varchar(500)
declare @IsKey tinyint
declare @IsString tinyint
declare @NbOfLevel int
declare @Level1ID int, @Level2ID int, @Level3ID int, @Level4ID int, @Level5ID int, @Level6ID int, @Level7ID int, @Level8ID int, @Level9ID int

BEGIN
	Set NOCOUNT ON

	Select @Level1ID =0, @Level2ID =0, @Level3ID =0, @Level4ID =0, @Level5ID =0, @Level6ID =0, @Level7ID =0, @Level8ID =0, @Level8ID =0
	if Len(@LevelString) > 0 
		Begin
			exec dbo.stp_ParseStringForOptionLevel @LevelString , @Level1ID output, @Level2ID output, @Level3ID output, @Level4ID output, @Level5ID output,
			@Level6ID output, @Level7ID output, @Level8ID output, @Level9ID output
		end

	declare Keytab cursor FAST_FORWARD for
		select f.KeyCombinationID,kc.eeTableKeysID from Formula f INNER JOIN KeyCombination kc On f.KeyCombinationID = kc.KeyCombinationID
			Where f.ProductsID = @ProductsID order by eeTableKeysid			

	open Keytab
	fetch next from Keytab into @Keycombinationid, @eeTableKeysid

	select @keycount = keycount from  keycombination where keycombinationid = @keycombinationid
	select @reccnt = 1


	while @@Fetch_status = 0
		begin
			select @ColumnName = Columnname, @IsKey = IsKey, @IsString = IsString from eeTablekeys where eeTablekeysid = @eeTablekeysid

			select @keyvalue = case @columnname 
				when 'Productsid' then cast(@Productsid as varchar(10))  
				when 'optionsid' then cast(@optionsid as varchar(10)) 
				when 'eecoveragelevelsid' then cast(@eecoveragelevelsid  as varchar(10)) 
				when 'employersid' then cast(@employersid as varchar(10)) 
				when 'personsid' then cast(@PersonsID as varchar(10)) 
				when 'OptionsLevels1ID' then cast(@Level1ID as varchar(10))
				when 'OptionsLevels2ID' then cast(@Level2ID as varchar(10))
				when 'OptionsLevels3ID' then cast(@Level3ID as varchar(10))
				when 'OptionsLevels4ID' then cast(@Level4ID as varchar(10))
				when 'OptionsLevels5ID' then cast(@Level5ID as varchar(10))
				when 'OptionsLevels6ID' then cast(@Level6ID as varchar(10))
				when 'OptionsLevels7ID' then cast(@Level7ID as varchar(10))
				when 'OptionsLevels8ID' then cast(@Level8ID as varchar(10))
				when 'OptionsLevels9ID' then cast(@Level9ID as varchar(10))
			    end 


			if @columnname != 'ProductsID' and @columnname != 'OptionsID' 
				and @columnname != 'eeCoverageLevelsID' and @columnname != 'EmployersID' 
				and @columnname != 'PersonsID' and @columnname != 'OptionsLevels1ID'
				and @columnname != 'OptionsLevels2ID' and @columnname != 'OptionsLevels3ID'
				and @columnname != 'OptionsLevels4ID' and @columnname != 'OptionsLevels5ID' 
				and @columnname != 'OptionsLevels6ID' and @columnname != 'OptionsLevels7ID' 
				and @columnname != 'OptionsLevels8ID' and @columnname != 'OptionsLevels9ID'
				begin
					select @cmd = 'select @keyvalue=' + @columnname + ' from persons where personsid = ' + ltrim(str(@PersonsID))
					select @parmdef = N'@keyvalue varchar(10) output'
					exec sp_executesql @cmd, @parmdef, @keyvalue=@keyvalue output
				end

			if (@reccnt < @keycount) 
    			begin
					if @reccnt  = 1
						select @strg =	'select formulavaluesid from formulavalues where keycombinationid = ' 
						    + ltrim(str(@KeycombinationID)) +
						    ' and eetablekeysid = ' + ltrim(str(@eeTablekeysid)) 
						    + ' and keyvalue = "'+ ltrim(isnull(@Keyvalue,-1)) + 
						    '" and ProductsID = ' + ltrim(@ProductsID) + ' and EmployersID = ' 
						    + ltrim(str(@EmployersID))
					else 
						select @strg = 	'select formulavaluesid from formulavalues where keycombinationid = ' 
						    + ltrim(str(@KeycombinationID)) +
						    ' and eetablekeysid = '+ ltrim(str(@eeTablekeysid)) 
						    + ' and keyvalue = "'+ ltrim(isnull(@Keyvalue,-1)) + '" and ProductsID = ' 
						    + ltrim(@ProductsID) + ' and EmployersID = ' + ltrim(@EmployersID) 
						    + ' and FormulavaluesID in (' + @strg + ')'
				end

			if (@reccnt = @keycount) 
				begin
					if @strg is null
						select @strg = 	'select @formulavaluesid=formulavaluesid from formulavalues where keycombinationid = ' 
                                    			+ ltrim(str(@KeycombinationID)) + ' and eetablekeysid = ' 
                                    			+ ltrim(str(@eeTablekeysid)) + ' and keyvalue = "'+ ltrim(isnull(@Keyvalue,-1)) + 
				    			'"  and ProductsID = '+ ltrim(@ProductsID)  + '  and EmployersID = ' 
                                    			+ ltrim(@EmployersID)					
					else			
						select @strg = 'select @formulavaluesid=formulavaluesid from formulavalues where keycombinationid = ' 
						+ ltrim(str(@KeycombinationID)) + ' and eetablekeysid = ' 
						+ ltrim(str(@eeTablekeysid)) + ' and keyvalue = "'+ ltrim(cast(@Keyvalue as varchar(10))) + 
						    '" and ProductsID = ' + ltrim(@ProductsID) + '  and EmployersID = ' 
						+ ltrim(@EmployersID) + ' and FormulavaluesID in ' + '(' + @strg + ')'
				end

			fetch next from Keytab into @Keycombinationid, @eeTableKeysid
			select @reccnt = @reccnt + 1
		end
close Keytab
deallocate Keytab

select @parmdef = N'@formulavaluesid int output'
--PRINT @strg
exec sp_executesql @strg, @parmdef, @formulavaluesid output

if (@formulavaluesid is null )
	select @formulavaluesid = 0


--select @FormulaValuesID
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



