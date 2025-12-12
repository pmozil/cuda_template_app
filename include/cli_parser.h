#pragma once

#ifndef CLI_PARSER_H
#define CLI_PARSER_H

#include "config.h"

class CLIParser {
public:
  static bool parse(int argc, char **argv, SimulationConfig &config);

  static void print_usage(const char *program_name);

private:
  static bool parse_double(const char *str, double &value);

  static bool parse_int(const char *str, int &value);
};

#endif // CLI_PARSER_H
