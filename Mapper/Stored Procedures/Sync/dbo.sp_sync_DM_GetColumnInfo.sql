CREATE PROCEDURE stage.sp_sync_DM_GetColumnInfo
								(
								@varTableName as varchar(255)
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


declare @no varchar(35), @yes varchar(35), @none varchar(35)
select @no = 'no'
select @yes = 'yes'
select @none = 'none'

declare @objid int
declare @sysobj_type char(2)
select @objid = object_id, @sysobj_type = type from sys.objects where object_id = object_id(@varTableName)

-- SET UP NUMERIC TYPES: THESE WILL HAVE NON-BLANK PREC/SCALE
declare @numtypes nvarchar(80)
select @numtypes = N'tinyint,smallint,decimal,int,real,money,float,numeric,smallmoney'

-- INFO FOR EACH COLUMN
select
		'Column_name'			= name,
		'Type'					= type_name(user_type_id),
		'ColumnOrder'			= column_id,
		'Computed'				= case when is_computed = 0 then @no else @yes end,
		'Length'				= convert(int, max_length),
		'Prec'					= case when charindex(type_name(system_type_id), @numtypes) > 0
									then convert(char(5),ColumnProperty(object_id, name, 'precision'))
									else '     ' end,
		'Scale'					= case when charindex(type_name(system_type_id), @numtypes) > 0
									then convert(char(5),OdbcScale(system_type_id,scale))
									else '     ' end,
		'Nullable'				= case when is_nullable = 0 then @no else @yes end,
		'TrimTrailingBlanks'	= case ColumnProperty(@objid, name, 'UsesAnsiTrim')
									when 1 then @no
									when 0 then @yes
									else '(n/a)' end,
		'FixedLenNullInSource'	=  CASE
        WHEN Type_name(system_type_id) NOT IN ( 'varbinary', 'varchar', 
                                                'binary', 'char' ) THEN '(n/a)'
        WHEN is_nullable = 0 THEN @no
        ELSE @yes
    END 
from sys.columns 
where object_id = @objid 
and is_identity = 0
order by column_id

/*
https://stackoverflow.com/questions/7331954/what-does-fixedlennullinsource-in-sp-help-mean
*/








IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

dba.stagetodbo
go
